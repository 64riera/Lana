//
//  BudgetAlertService.swift
//  Lana
//
//  Walks every budget on app launch, computes its current-period
//  progress via `BudgetCalculator`, and posts a one-shot
//  notification the first time spending crosses each enabled
//  threshold (75 / 90 / 100 %).
//
//  Threshold tracking lives on the budget itself
//  (`lastAlertThreshold` + `lastAlertPeriodKey`). When the period
//  rolls over, the service resets the tracker so the next period's
//  alerts can fire again.
//
//  Why "highest threshold reached" instead of one record per
//  threshold:
//   We only ever fire forward. If a user already crossed 75% and
//   then crosses 90%, we want the 90% alert (and never the 75%
//   again). Storing only the maximum makes that trivial.
//

import Foundation
import OSLog

@MainActor
struct BudgetAlertService {
    let repositories: LanaRepositories
    /// Closure that posts a single alert. Defaults to forwarding to
    /// `NotificationScheduler.postBudgetAlert`. Tests inject a
    /// no-op so they exercise the state machine without dragging
    /// the UN center (which crashes inside the test runner).
    let postAlert: (UUID, String, Int) async -> Void
    private let calendar: Calendar
    private let logger = Logger(subsystem: "sergio.Lana", category: "budgetAlerts")

    init(
        repositories: LanaRepositories,
        scheduler: NotificationScheduler = NotificationScheduler(),
        calendar: Calendar = .current
    ) {
        self.repositories = repositories
        self.postAlert = { budgetID, name, threshold in
            await scheduler.postBudgetAlert(
                budgetID: budgetID,
                categoryName: name,
                threshold: threshold
            )
        }
        self.calendar = calendar
    }

    /// Test-only init that injects an arbitrary post-alert closure.
    init(
        repositories: LanaRepositories,
        postAlert: @escaping (UUID, String, Int) async -> Void,
        calendar: Calendar = .current
    ) {
        self.repositories = repositories
        self.postAlert = postAlert
        self.calendar = calendar
    }

    /// Evaluates every budget once and persists tracker updates
    /// for the ones that fired. Returns the number of alerts
    /// posted, mostly for tests and debug logging.
    @discardableResult
    func evaluate(now: Date = Date()) async -> Int {
        do {
            let budgets = try await repositories.budget.fetchAll()
            let transactions = try await repositories.transaction.fetchAll()
            var fired = 0

            for budget in budgets {
                let progress = BudgetCalculator.progress(
                    for: budget,
                    in: transactions,
                    now: now,
                    calendar: calendar
                )
                let periodKey = BudgetCalculator.periodKey(
                    for: budget.period,
                    in: now,
                    calendar: calendar
                )

                // Reset tracker on period rollover so the next
                // period's thresholds can fire fresh.
                if budget.lastAlertPeriodKey != periodKey {
                    budget.lastAlertThreshold = 0
                    budget.lastAlertPeriodKey = periodKey
                }

                let reached = progress.thresholdReached
                guard reached > budget.lastAlertThreshold else { continue }
                guard isAlertEnabled(reached, on: budget) else {
                    // Threshold reached but alert disabled —
                    // still bump the tracker so we don't keep
                    // rechecking on every launch.
                    budget.lastAlertThreshold = reached
                    try await repositories.budget.update(budget)
                    continue
                }

                await postAlert(
                    budget.id,
                    budget.category?.name ?? String(localized: "Uncategorized"),
                    reached
                )
                budget.lastAlertThreshold = reached
                try await repositories.budget.update(budget)
                fired += 1
            }
            if fired > 0 {
                logger.info("Posted \(fired, privacy: .public) budget alerts")
            }
            return fired
        } catch {
            logger.error(
                "Budget alert evaluation failed: \(String(reflecting: error), privacy: .public)"
            )
            return 0
        }
    }

    private func isAlertEnabled(_ threshold: Int, on budget: Budget) -> Bool {
        switch threshold {
        case 75: return budget.alertAt75
        case 90: return budget.alertAt90
        case 100: return budget.alertAt100
        default: return false
        }
    }
}
