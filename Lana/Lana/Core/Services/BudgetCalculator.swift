//
//  BudgetCalculator.swift
//  Lana
//
//  Pure helpers for budget math:
//   - the calendar window the current period covers
//   - a stable string key for that window (used by the alert
//     service to detect period rollover)
//   - the spent amount + percentage of a budget against a set of
//     transactions
//
//  No SwiftData, no SwiftUI. The view models and the alert service
//  are thin coordinators on top of these functions.
//

import Foundation

enum BudgetCalculator {
    /// One snapshot of a budget's progress for the current period.
    struct Progress: Equatable {
        let budgetID: UUID
        let amount: Decimal
        let spent: Decimal
        let periodStart: Date
        let periodEnd: Date // exclusive

        /// `0.0` for "no spending yet", can exceed `1.0` if the
        /// user is over budget. Returns `0` when `amount == 0` to
        /// avoid divide-by-zero in views.
        var fraction: Double {
            guard amount > 0 else { return 0 }
            let spentDouble = NSDecimalNumber(decimal: spent).doubleValue
            let amountDouble = NSDecimalNumber(decimal: amount).doubleValue
            return spentDouble / amountDouble
        }

        var isOverBudget: Bool { spent > amount }

        /// Highest threshold (75/90/100) reached by `fraction`, or
        /// `0` if none yet. Used by the alert service.
        var thresholdReached: Int {
            if fraction >= 1.0 { return 100 }
            if fraction >= 0.9 { return 90 }
            if fraction >= 0.75 { return 75 }
            return 0
        }
    }

    /// Half-open range covering the current period for `period`,
    /// containing `now`. Monthly = calendar month containing now.
    /// Weekly = calendar week (locale-aware first weekday)
    /// containing now.
    static func currentPeriodRange(
        for period: BudgetPeriod,
        now: Date,
        calendar: Calendar
    ) -> Range<Date> {
        let component: Calendar.Component
        switch period {
        case .weekly: component = .weekOfYear
        case .monthly: component = .month
        }
        guard let interval = calendar.dateInterval(of: component, for: now) else {
            return now..<now
        }
        return interval.start..<interval.end
    }

    /// Stable key for the period containing `date`. Used by the
    /// alert service to detect rollover from one period to the next
    /// without storing the full date.
    static func periodKey(
        for period: BudgetPeriod,
        in date: Date,
        calendar: Calendar
    ) -> String {
        let components: DateComponents
        switch period {
        case .monthly:
            components = calendar.dateComponents([.year, .month], from: date)
            return String(format: "%04d-%02d", components.year ?? 0, components.month ?? 0)
        case .weekly:
            components = calendar.dateComponents(
                [.yearForWeekOfYear, .weekOfYear],
                from: date
            )
            return String(
                format: "%04d-W%02d",
                components.yearForWeekOfYear ?? 0,
                components.weekOfYear ?? 0
            )
        }
    }

    /// Spent amount + period bounds for `budget`, computed by
    /// summing every expense transaction in `transactions` whose
    /// category id matches and whose date falls inside the current
    /// period.
    static func progress(
        for budget: Budget,
        in transactions: [Transaction],
        now: Date,
        calendar: Calendar
    ) -> Progress {
        let range = currentPeriodRange(for: budget.period, now: now, calendar: calendar)
        let categoryID = budget.category?.id

        let spent = transactions.reduce(Decimal(0)) { partial, transaction in
            guard transaction.type == .expense,
                  let categoryID,
                  transaction.category?.id == categoryID,
                  range.contains(transaction.date)
            else { return partial }
            return partial + transaction.amount
        }

        return Progress(
            budgetID: budget.id,
            amount: budget.amount,
            spent: spent,
            periodStart: range.lowerBound,
            periodEnd: range.upperBound
        )
    }
}
