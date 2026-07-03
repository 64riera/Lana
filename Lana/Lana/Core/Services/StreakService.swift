//
//  StreakService.swift
//  Lana
//
//  Manages the user's consecutive-day logging streak. The streak model
//  is a singleton row in SwiftData — this service fetches or creates it
//  and provides the mutation + query API.
//
//  Calendar logic uses the user's local calendar so that "today" always
//  means the local day, regardless of UTC offset.
//
//  Not protocol-wrapped: there is only one implementation and no
//  substitution need. Tests exercise the logic through an in-memory
//  ModelContainer, same as the repository tests.
//

import Foundation
import OSLog
import SwiftData
import SwiftUI

/// State of the user's logging streak, derived from `StreakSnapshot`
/// plus the current calendar date. Used by the dashboard's StreakCard.
enum StreakState: Equatable, Sendable {
    /// Logged today — streak alive and well.
    case active(days: Int)
    /// Yesterday was active, today not yet — still saveable.
    case atRisk(days: Int)
    /// Gap > 1 day — streak was lost.
    case broken(previousBest: Int)
    /// No history yet.
    case none
}

/// Read-only snapshot returned to the UI layer.
struct StreakSnapshot: Equatable, Sendable {
    let currentCount: Int
    let longestCount: Int
    let isActiveToday: Bool
    let lastActiveDate: Date?
    let totalActiveDays: Int
}

@MainActor
final class StreakService {
    private let context: ModelContext
    private let calendar: Calendar
    private let logger = Logger(subsystem: "sergio.Lana", category: "streak")

    init(context: ModelContext, calendar: Calendar = .current) {
        self.context = context
        self.calendar = calendar
    }

    // MARK: - Public API

    /// Records that the user logged a transaction on `date`. If this is
    /// a new calendar day compared to the last active date, the streak
    /// is updated accordingly.
    func recordActivity(on date: Date) {
        let streak = fetchOrCreate()
        let activityDay = calendar.startOfDay(for: date)
        let today = calendar.startOfDay(for: Date())

        // Only count days up to today — future-dated transactions
        // should not inflate the streak.
        let effectiveDay = min(activityDay, today)

        guard let lastActive = streak.lastActiveDate else {
            // First ever activity.
            streak.currentCount = 1
            streak.longestCount = 1
            streak.lastActiveDate = effectiveDay
            streak.streakStartDate = effectiveDay
            streak.totalActiveDays = 1
            streak.updatedAt = Date()
            save()
            return
        }

        let lastDay = calendar.startOfDay(for: lastActive)

        if calendar.isDate(effectiveDay, inSameDayAs: lastDay) {
            // Same day — no streak change.
            return
        }

        let daysBetween = calendar.dateComponents(
            [.day], from: lastDay, to: effectiveDay
        ).day ?? 0

        if daysBetween == 1 {
            // Next consecutive day.
            streak.currentCount += 1
        } else if daysBetween == -1 {
            // Backdated to the day before the last active — extend
            // the streak backward.
            streak.currentCount += 1
            streak.streakStartDate = effectiveDay
        } else if daysBetween < -1 {
            // Backdated further than one day before last active.
            // Don't break or extend — just count the active day.
            streak.totalActiveDays += 1
            streak.updatedAt = Date()
            save()
            return
        } else {
            // Gap > 1 day forward — streak broken.
            streak.currentCount = 1
            streak.streakStartDate = effectiveDay
        }

        // Update high-water mark.
        if streak.currentCount > streak.longestCount {
            streak.longestCount = streak.currentCount
        }

        // Only advance lastActiveDate forward, never backward.
        if effectiveDay > lastDay {
            streak.lastActiveDate = effectiveDay
        }

        streak.totalActiveDays += 1
        streak.updatedAt = Date()
        save()
    }

    /// Returns the current streak snapshot for the UI.
    func currentStreak() -> StreakSnapshot {
        let streak = fetchOrCreate()
        let isActiveToday: Bool
        if let lastActive = streak.lastActiveDate {
            isActiveToday = calendar.isDateInToday(lastActive)
        } else {
            isActiveToday = false
        }
        return StreakSnapshot(
            currentCount: streak.currentCount,
            longestCount: streak.longestCount,
            isActiveToday: isActiveToday,
            lastActiveDate: streak.lastActiveDate,
            totalActiveDays: streak.totalActiveDays
        )
    }

    /// Derives the dashboard-facing `StreakState` from the current
    /// snapshot and today's date.
    func streakState() -> StreakState {
        let snapshot = currentStreak()
        guard let lastActive = snapshot.lastActiveDate else {
            return .none
        }

        if snapshot.isActiveToday {
            return .active(days: snapshot.currentCount)
        }

        let lastDay = calendar.startOfDay(for: lastActive)
        let yesterday = calendar.date(byAdding: .day, value: -1, to: calendar.startOfDay(for: Date()))!

        if calendar.isDate(lastDay, inSameDayAs: yesterday) {
            return .atRisk(days: snapshot.currentCount)
        }

        return .broken(previousBest: snapshot.longestCount)
    }

    /// Rebuilds the streak from all transaction dates. Called only once
    /// when the Streak row doesn't exist yet (first launch after this
    /// feature is added to an existing install).
    func rebuildFromHistory(using transactionRepository: any TransactionRepository) async {
        let streak = fetchOrCreate()
        guard streak.lastActiveDate == nil else { return }

        do {
            let allTransactions = try await transactionRepository.fetchAll()
            guard !allTransactions.isEmpty else { return }

            // Collect distinct active days.
            var activeDays = Set<Date>()
            for transaction in allTransactions {
                activeDays.insert(calendar.startOfDay(for: transaction.date))
            }

            let sorted = activeDays.sorted()
            streak.totalActiveDays = sorted.count

            // Walk forward to find the current streak ending at today
            // or yesterday.
            var currentRun = 1
            var longestRun = 1
            var currentRunStart = sorted[0]

            for i in 1..<sorted.count {
                let gap = calendar.dateComponents([.day], from: sorted[i - 1], to: sorted[i]).day ?? 0
                if gap == 1 {
                    currentRun += 1
                } else {
                    if currentRun > longestRun { longestRun = currentRun }
                    currentRun = 1
                    currentRunStart = sorted[i]
                }
            }
            if currentRun > longestRun { longestRun = currentRun }

            streak.currentCount = currentRun
            streak.longestCount = longestRun
            streak.lastActiveDate = sorted.last
            streak.streakStartDate = currentRunStart
            streak.updatedAt = Date()
            save()
        } catch {
            logger.error("Failed to rebuild streak from history: \(String(reflecting: error), privacy: .public)")
        }
    }

    // MARK: - Private

    private func fetchOrCreate() -> Streak {
        let descriptor = FetchDescriptor<Streak>()
        if let existing = try? context.fetch(descriptor).first {
            return existing
        }
        let streak = Streak()
        context.insert(streak)
        save()
        return streak
    }

    private func save() {
        do {
            try context.save()
        } catch {
            logger.error("Failed to save streak: \(String(reflecting: error), privacy: .public)")
        }
    }
}

// MARK: - Environment

extension EnvironmentValues {
    @Entry var streakService: StreakService? = nil
}
