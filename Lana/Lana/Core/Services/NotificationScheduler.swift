//
//  NotificationScheduler.swift
//  Lana
//
//  Thin wrapper around `UNUserNotificationCenter` for the recurring
//  reminders feature. Handles three things:
//   - asking for authorization the first time we need it
//   - scheduling a one-shot calendar trigger per template
//   - cancelling a previously scheduled reminder
//
//  Why one notification per template (not one per occurrence):
//   The recurrence engine advances `nextDueDate` after generating
//   past-due transactions, so each template only ever has one
//   "next" date in the future. We schedule a reminder for that
//   one date and re-schedule on every save / engine run. This
//   keeps the notification queue tiny and avoids juggling
//   exhaustive future schedules.
//
//  Authorization model: requested lazily on the first
//  `schedule(...)` call. If the user denies, scheduling becomes a
//  no-op — silently — because Lana works fine without reminders.
//

import Foundation
import OSLog
import UserNotifications

struct NotificationScheduler: Sendable {
    private let center: UNUserNotificationCenter
    private let logger = Logger(subsystem: "sergio.Lana", category: "notifications")

    init(center: UNUserNotificationCenter = .current()) {
        self.center = center
    }

    /// Stable identifier for a template's reminder. Stays the same
    /// across reschedules so subsequent calls overwrite previous
    /// pending requests.
    static func identifier(for templateID: UUID) -> String {
        "recurring-\(templateID.uuidString)"
    }

    /// Asks for notification authorization if the user has not yet
    /// answered. Returns `true` if scheduling will work. Safe to
    /// call repeatedly.
    func requestAuthorizationIfNeeded() async -> Bool {
        let settings = await center.notificationSettings()
        switch settings.authorizationStatus {
        case .authorized, .provisional, .ephemeral:
            return true
        case .denied:
            return false
        case .notDetermined:
            do {
                return try await center.requestAuthorization(options: [.alert, .sound])
            } catch {
                logger.error(
                    "Notification authorization request failed: \(String(reflecting: error), privacy: .public)"
                )
                return false
            }
        @unknown default:
            return false
        }
    }

    /// Schedules a calendar-trigger reminder for `template`, fired
    /// `template.notifyDaysBefore` days before `template.nextDueDate`.
    /// No-op if the resulting fire date is in the past, if the
    /// template is paused, or if `notifyDaysBefore` is `0`.
    func schedule(for template: RecurringTransaction) async {
        guard template.notifyDaysBefore > 0, !template.isPaused else {
            cancel(templateID: template.id)
            return
        }

        let calendar = Calendar.current
        guard let fireDate = calendar.date(
            byAdding: .day,
            value: -template.notifyDaysBefore,
            to: template.nextDueDate
        ), fireDate > Date() else {
            cancel(templateID: template.id)
            return
        }

        guard await requestAuthorizationIfNeeded() else { return }

        let content = UNMutableNotificationContent()
        content.title = template.name
        content.body = String(
            format: String(localized: "Charge tomorrow"),
            template.name
        )
        content.sound = .default

        let triggerComponents = calendar.dateComponents(
            [.year, .month, .day, .hour, .minute],
            from: fireDate
        )
        let trigger = UNCalendarNotificationTrigger(
            dateMatching: triggerComponents,
            repeats: false
        )
        let request = UNNotificationRequest(
            identifier: Self.identifier(for: template.id),
            content: content,
            trigger: trigger
        )

        do {
            try await center.add(request)
        } catch {
            logger.error(
                "Failed to schedule notification: \(String(reflecting: error), privacy: .public)"
            )
        }
    }

    /// Removes any pending reminder for `templateID`. Idempotent.
    func cancel(templateID: UUID) {
        center.removePendingNotificationRequests(
            withIdentifiers: [Self.identifier(for: templateID)]
        )
    }

    // MARK: - Budget alerts

    /// Posts an immediate notification announcing that a budget has
    /// crossed a spending threshold. Each `(budgetID, threshold)`
    /// pair gets a unique identifier so multiple thresholds can
    /// coexist in the notification center until the user dismisses
    /// them. No-op if the user has not authorized notifications.
    func postBudgetAlert(
        budgetID: UUID,
        categoryName: String,
        threshold: Int
    ) async {
        guard await requestAuthorizationIfNeeded() else { return }

        let content = UNMutableNotificationContent()
        content.title = String(
            format: String(localized: "Budget alert title"),
            categoryName
        )
        content.body = String(
            format: String(localized: "Budget alert body"),
            threshold
        )
        content.sound = .default

        // 1-second trigger so the system schedules it cleanly even
        // if we're called rapidly during a launch evaluation pass.
        let trigger = UNTimeIntervalNotificationTrigger(
            timeInterval: 1,
            repeats: false
        )
        let request = UNNotificationRequest(
            identifier: "budget-\(budgetID.uuidString)-\(threshold)",
            content: content,
            trigger: trigger
        )

        do {
            try await center.add(request)
        } catch {
            logger.error(
                "Failed to post budget alert: \(String(reflecting: error), privacy: .public)"
            )
        }
    }
}
