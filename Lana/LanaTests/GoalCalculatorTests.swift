//
//  GoalCalculatorTests.swift
//  LanaTests
//
//  Pure-function tests for goal progress math.
//

import Foundation
import Testing
@testable import Lana

@MainActor
struct GoalCalculatorTests {
    private let calendar = Calendar(identifier: .gregorian)

    private func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        var components = DateComponents()
        components.year = year
        components.month = month
        components.day = day
        return calendar.date(from: components)!
    }

    @Test func progressFractionAndRemaining() {
        let goal = Goal(name: "Car", targetAmount: 200_000, currentAmount: 50_000)
        let p = GoalCalculator.progress(for: goal)
        #expect(p.fraction == 0.25)
        #expect(p.remaining == 150_000)
        #expect(p.isComplete == false)
    }

    @Test func completionWhenCurrentMeetsTarget() {
        let goal = Goal(name: "Car", targetAmount: 100, currentAmount: 100)
        let p = GoalCalculator.progress(for: goal)
        #expect(p.isComplete == true)
        #expect(p.fraction == 1.0)
        #expect(p.remaining == 0)
    }

    @Test func monthlySavingsWithDeadline() {
        let goal = Goal(
            name: "Trip",
            targetAmount: 12_000,
            currentAmount: 0,
            deadline: date(2026, 10, 10)
        )
        let p = GoalCalculator.progress(
            for: goal,
            now: date(2026, 4, 10),
            calendar: calendar
        )
        // 6 months + 0 days → 6 effective months.
        // 12 000 / 6 = 2 000.
        #expect(p.monthlySavingsNeeded == 2_000)
    }

    @Test func monthlySavingsPartialMonth() {
        let goal = Goal(
            name: "Trip",
            targetAmount: 10_000,
            currentAmount: 0,
            deadline: date(2026, 7, 25)
        )
        let p = GoalCalculator.progress(
            for: goal,
            now: date(2026, 4, 10),
            calendar: calendar
        )
        // 3 months + 15 days → 4 effective months.
        // 10 000 / 4 = 2 500.
        #expect(p.monthlySavingsNeeded == 2_500)
    }

    @Test func noDeadlineMeansNilMonthlySavings() {
        let goal = Goal(name: "Fund", targetAmount: 50_000)
        let p = GoalCalculator.progress(for: goal)
        #expect(p.monthlySavingsNeeded == nil)
    }

    @Test func pastDeadlineReturnsNil() {
        let goal = Goal(
            name: "Missed",
            targetAmount: 10_000,
            currentAmount: 5_000,
            deadline: date(2025, 1, 1)
        )
        let p = GoalCalculator.progress(
            for: goal,
            now: date(2026, 4, 10),
            calendar: calendar
        )
        #expect(p.monthlySavingsNeeded == nil)
    }

    @Test func zeroTargetDoesNotCrash() {
        let goal = Goal(name: "Empty", targetAmount: 0)
        let p = GoalCalculator.progress(for: goal)
        #expect(p.fraction == 0)
        #expect(p.remaining == 0)
    }
}
