//
//  GoalCalculator.swift
//  Lana
//
//  Pure helpers for goal math:
//   - progress fraction
//   - remaining amount
//   - monthly savings rate required to hit the deadline
//
//  No SwiftData, no SwiftUI. The view model and the list consume
//  these directly.
//

import Foundation

enum GoalCalculator {
    /// Snapshot of a goal's current state.
    struct Progress: Equatable {
        let goalID: UUID
        let target: Decimal
        let current: Decimal
        let remaining: Decimal
        let fraction: Double
        let isComplete: Bool
        /// How much the user needs to save every month to reach the
        /// target by `deadline`. `nil` when there is no deadline.
        let monthlySavingsNeeded: Decimal?
    }

    /// Computes the progress snapshot for `goal` as of `now`.
    static func progress(
        for goal: Goal,
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> Progress {
        let current = goal.currentAmount
        let target = goal.targetAmount
        let remaining = max(target - current, 0)
        let fraction: Double = target > 0
            ? NSDecimalNumber(decimal: current).doubleValue
                / NSDecimalNumber(decimal: target).doubleValue
            : 0

        let monthly: Decimal?
        if let deadline = goal.deadline {
            monthly = monthlySavingsNeeded(
                remaining: remaining,
                deadline: deadline,
                now: now,
                calendar: calendar
            )
        } else {
            monthly = nil
        }

        return Progress(
            goalID: goal.id,
            target: target,
            current: current,
            remaining: remaining,
            fraction: fraction,
            isComplete: current >= target,
            monthlySavingsNeeded: monthly
        )
    }

    /// How much the user needs to save per month to close `remaining`
    /// by `deadline`. Returns `nil` if the deadline has passed; returns
    /// `remaining` (i.e. "all at once") if less than one month left.
    static func monthlySavingsNeeded(
        remaining: Decimal,
        deadline: Date,
        now: Date,
        calendar: Calendar
    ) -> Decimal? {
        guard remaining > 0 else { return 0 }
        guard deadline > now else { return nil }

        let components = calendar.dateComponents(
            [.month, .day],
            from: now,
            to: deadline
        )
        let months = components.month ?? 0
        let days = components.day ?? 0

        // Fewer than 30 days left → treat as one final lump.
        if months == 0 && days < 30 { return remaining }
        // Partial month (e.g. 3 months and 15 days) → round up.
        let effectiveMonths = months + (days > 0 ? 1 : 0)
        guard effectiveMonths > 0 else { return remaining }

        return remaining / Decimal(effectiveMonths)
    }
}
