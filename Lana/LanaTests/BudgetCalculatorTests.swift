//
//  BudgetCalculatorTests.swift
//  LanaTests
//
//  Pure-function tests for the budget math.
//

import Foundation
import Testing
@testable import Lana

@MainActor
struct BudgetCalculatorTests {
    private let calendar = Calendar(identifier: .gregorian)

    private func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        var components = DateComponents()
        components.year = year
        components.month = month
        components.day = day
        return calendar.date(from: components)!
    }

    @Test func currentPeriodRangeCoversMonth() {
        let now = date(2026, 4, 15)
        let range = BudgetCalculator.currentPeriodRange(
            for: .monthly,
            now: now,
            calendar: calendar
        )
        #expect(range.lowerBound == date(2026, 4, 1))
        #expect(range.upperBound == date(2026, 5, 1))
    }

    @Test func periodKeyIsStable() {
        let monthlyKey = BudgetCalculator.periodKey(
            for: .monthly,
            in: date(2026, 4, 7),
            calendar: calendar
        )
        #expect(monthlyKey == "2026-04")

        let weeklyKey = BudgetCalculator.periodKey(
            for: .weekly,
            in: date(2026, 4, 7),
            calendar: calendar
        )
        // Don't assert exact week — locale-dependent — but verify
        // the format and that it changes across weeks.
        #expect(weeklyKey.hasPrefix("2026-W"))
        let nextWeekKey = BudgetCalculator.periodKey(
            for: .weekly,
            in: date(2026, 4, 21),
            calendar: calendar
        )
        #expect(weeklyKey != nextWeekKey)
    }

    @Test func progressSumsOnlyExpensesInPeriod() {
        let category = Category(name: "Food", type: .expense)
        let budget = Budget(amount: 1_000, period: .monthly, category: category)

        let inPeriod = Transaction(
            amount: 200,
            date: date(2026, 4, 5),
            type: .expense,
            category: category
        )
        let income = Transaction(
            amount: 5_000,
            date: date(2026, 4, 6),
            type: .income,
            category: category
        )
        let outOfPeriod = Transaction(
            amount: 999,
            date: date(2026, 3, 30),
            type: .expense,
            category: category
        )
        let otherCategory = Transaction(
            amount: 50,
            date: date(2026, 4, 5),
            type: .expense,
            category: Category(name: "Transport", type: .expense)
        )

        let progress = BudgetCalculator.progress(
            for: budget,
            in: [inPeriod, income, outOfPeriod, otherCategory],
            now: date(2026, 4, 15),
            calendar: calendar
        )
        #expect(progress.spent == 200)
        #expect(progress.fraction == 0.2)
        #expect(progress.isOverBudget == false)
        #expect(progress.thresholdReached == 0)
    }

    @Test func thresholdReachedReportsHighestCrossed() {
        let category = Category(name: "Food", type: .expense)
        let budget = Budget(amount: 100, period: .monthly, category: category)

        let near75 = Transaction(
            amount: 80, date: date(2026, 4, 5), type: .expense, category: category
        )
        let near90 = Transaction(
            amount: 92, date: date(2026, 4, 5), type: .expense, category: category
        )
        let over = Transaction(
            amount: 150, date: date(2026, 4, 5), type: .expense, category: category
        )

        #expect(
            BudgetCalculator.progress(
                for: budget, in: [near75], now: date(2026, 4, 10), calendar: calendar
            ).thresholdReached == 75
        )
        #expect(
            BudgetCalculator.progress(
                for: budget, in: [near90], now: date(2026, 4, 10), calendar: calendar
            ).thresholdReached == 90
        )
        #expect(
            BudgetCalculator.progress(
                for: budget, in: [over], now: date(2026, 4, 10), calendar: calendar
            ).thresholdReached == 100
        )
    }
}
