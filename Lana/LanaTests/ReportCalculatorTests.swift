//
//  ReportCalculatorTests.swift
//  LanaTests
//
//  Pure-function tests for the reports math.
//

import Foundation
import Testing
@testable import Lana

@MainActor
struct ReportCalculatorTests {
    private let calendar = Calendar(identifier: .gregorian)

    private func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        var c = DateComponents()
        c.year = year; c.month = month; c.day = day
        return calendar.date(from: c)!
    }

    @Test func monthlyBarsGroupsByMonth() {
        let range = date(2026, 1, 1)..<date(2026, 4, 1)
        let transactions = [
            Transaction(amount: 100, date: date(2026, 1, 15), type: .income),
            Transaction(amount: 30, date: date(2026, 1, 20), type: .expense),
            Transaction(amount: 50, date: date(2026, 3, 5), type: .expense),
        ]
        let bars = ReportCalculator.monthlyBars(
            transactions: transactions, in: range, calendar: calendar
        )
        #expect(bars.count == 3) // Jan, Feb, Mar
        #expect(bars[0].income == 100)
        #expect(bars[0].expense == 30)
        #expect(bars[1].income == 0) // Feb empty
        #expect(bars[2].expense == 50)
    }

    @Test func balanceTrendAccumulates() {
        let range = date(2026, 4, 1)..<date(2026, 4, 4)
        let transactions = [
            Transaction(amount: 100, date: date(2026, 4, 1), type: .income),
            Transaction(amount: 25, date: date(2026, 4, 2), type: .expense),
        ]
        let trend = ReportCalculator.balanceTrend(
            initialBalance: 500,
            transactions: transactions,
            in: range,
            calendar: calendar
        )
        #expect(trend.count == 3) // Apr 1, 2, 3
        #expect(trend[0].balance == 600) // 500 + 100
        #expect(trend[1].balance == 575) // 600 - 25
        #expect(trend[2].balance == 575) // no change on Apr 3
    }

    @Test func categoryDistributionLimitsResults() {
        let cat1 = Lana.Category(name: "Food", type: .expense, colorHex: "0xFF0000")
        let cat2 = Lana.Category(name: "Transport", type: .expense, colorHex: "0x00FF00")
        let range = date(2026, 4, 1)..<date(2026, 5, 1)
        let transactions = [
            Transaction(amount: 100, date: date(2026, 4, 5), type: .expense, category: cat1),
            Transaction(amount: 50, date: date(2026, 4, 6), type: .expense, category: cat2),
        ]
        let slices = ReportCalculator.categoryDistribution(
            transactions: transactions, in: range, limit: 1
        )
        #expect(slices.count == 1)
        #expect(slices.first?.name == "Food")
    }

    @Test func metricsComputeSavingsRateAndAverages() {
        let cat = Lana.Category(name: "Food", type: .expense)
        let range = date(2026, 4, 1)..<date(2026, 4, 11) // 10 days
        let transactions = [
            Transaction(amount: 1_000, date: date(2026, 4, 1), type: .income),
            Transaction(amount: 300, date: date(2026, 4, 3), type: .expense, category: cat),
            Transaction(amount: 200, date: date(2026, 4, 7), type: .expense, category: cat),
        ]
        let m = ReportCalculator.metrics(
            transactions: transactions, in: range, calendar: calendar
        )
        #expect(m.totalIncome == 1_000)
        #expect(m.totalExpense == 500)
        #expect(m.netSavings == 500)
        #expect(m.savingsRate == 0.5)
        #expect(m.averageDailyExpense == 50)
        #expect(m.topCategoryName == "Food")
    }

    @Test func insightsReportsSpendingChange() {
        let current = ReportCalculator.Metrics(
            totalIncome: 1_000, totalExpense: 800, netSavings: 200,
            savingsRate: 0.2, averageDailyExpense: 27,
            topCategoryName: "Food", highestSpendWeekday: "Monday"
        )
        let previous = ReportCalculator.Metrics(
            totalIncome: 1_000, totalExpense: 500, netSavings: 500,
            savingsRate: 0.5, averageDailyExpense: 17,
            topCategoryName: "Food", highestSpendWeekday: "Friday"
        )
        let insights = ReportCalculator.insights(current: current, previous: previous)
        #expect(insights.count >= 1)
        // Spending went from 500 → 800 = +60%
        #expect(insights.first?.text.contains("60") == true)
    }

    @Test func csvContainsHeaderAndRows() {
        let range = date(2026, 4, 1)..<date(2026, 5, 1)
        let transactions = [
            Transaction(amount: 42, date: date(2026, 4, 5), type: .expense),
        ]
        let csv = ReportCalculator.csv(transactions: transactions, in: range)
        let lines = csv.components(separatedBy: "\n")
        #expect(lines.count == 2) // header + 1 row
        #expect(lines[0].hasPrefix("Date,Type,Amount"))
    }

    @Test func rangeForWeekMonthYear() {
        let now = date(2026, 4, 10)
        let monthRange = ReportsViewModel.range(for: .month, now: now, calendar: calendar)
        #expect(monthRange.lowerBound == date(2026, 4, 1))
        #expect(monthRange.upperBound == date(2026, 5, 1))

        let yearRange = ReportsViewModel.range(for: .year, now: now, calendar: calendar)
        #expect(yearRange.lowerBound == date(2026, 1, 1))
        #expect(yearRange.upperBound == date(2027, 1, 1))
    }
}
