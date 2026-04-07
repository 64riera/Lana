//
//  DashboardViewModelTests.swift
//  LanaTests
//
//  Pure-function coverage for the dashboard math, plus an end-to-end
//  reload that exercises the repository wiring.
//

import Foundation
import Testing
@testable import Lana

@MainActor
struct DashboardViewModelTests {
    @Test func totalBalanceSumsInitialPlusIncomeMinusExpense() {
        let cash = Account(name: "Cash", type: .cash, initialBalance: 100)
        let bank = Account(name: "Bank", type: .debit, initialBalance: 500)
        let transactions = [
            Transaction(amount: 200, type: .income),
            Transaction(amount: 75, type: .expense),
            Transaction(amount: 50, type: .transfer), // ignored
        ]

        let total = DashboardViewModel.totalBalance(
            accounts: [cash, bank],
            allTransactions: transactions
        )
        #expect(total == Decimal(100 + 500 + 200 - 75))
    }

    @Test func currentMonthRangeSpansEntireMonth() {
        let calendar = Calendar(identifier: .gregorian)
        var components = DateComponents()
        components.year = 2026
        components.month = 4
        components.day = 15
        let mid = calendar.date(from: components)!
        let range = DashboardViewModel.currentMonthRange(now: mid, calendar: calendar)

        components.day = 1
        let firstOfMonth = calendar.date(from: components)!
        components.month = 5
        let firstOfNext = calendar.date(from: components)!

        #expect(range.lowerBound == firstOfMonth)
        #expect(range.upperBound == firstOfNext)
    }

    @Test func sumByTypeFiltersCorrectly() {
        let transactions = [
            Transaction(amount: 10, type: .expense),
            Transaction(amount: 20, type: .expense),
            Transaction(amount: 100, type: .income),
        ]
        #expect(DashboardViewModel.sum(transactions: transactions, of: .expense) == 30)
        #expect(DashboardViewModel.sum(transactions: transactions, of: .income) == 100)
    }

    @Test func dailyExpensesEmitsZeroForEmptyDays() {
        let calendar = Calendar(identifier: .gregorian)
        var components = DateComponents()
        components.year = 2026
        components.month = 4
        components.day = 1
        let day1 = calendar.date(from: components)!
        components.day = 2
        let day2 = calendar.date(from: components)!
        components.day = 4
        let day4 = calendar.date(from: components)!

        let range = day1..<calendar.date(byAdding: .day, value: 4, to: day1)!
        let transactions = [
            Transaction(amount: 10, date: day1, type: .expense),
            Transaction(amount: 5, date: day1, type: .expense),
            Transaction(amount: 7, date: day4, type: .expense),
            Transaction(amount: 50, date: day2, type: .income), // ignored
        ]

        let series = DashboardViewModel.dailyExpenses(
            in: range,
            transactions: transactions,
            calendar: calendar
        )
        #expect(series.count == 4)
        #expect(series[0].amount == 15)
        #expect(series[1].amount == 0)
        #expect(series[2].amount == 0)
        #expect(series[3].amount == 7)
    }

    @Test func topExpenseCategoriesAggregatesAndTrims() {
        let food = Category(name: "Food", type: .expense)
        let transport = Category(name: "Transport", type: .expense)
        let bills = Category(name: "Bills", type: .expense)
        let extra = Category(name: "Extra", type: .expense)

        let transactions = [
            Transaction(amount: 100, type: .expense, category: food),
            Transaction(amount: 50, type: .expense, category: food),
            Transaction(amount: 80, type: .expense, category: transport),
            Transaction(amount: 30, type: .expense, category: bills),
            Transaction(amount: 5, type: .expense, category: extra),
            Transaction(amount: 999, type: .income, category: food), // ignored
        ]

        let top = DashboardViewModel.topExpenseCategories(
            from: transactions,
            categories: [food, transport, bills, extra],
            limit: 3
        )
        #expect(top.count == 3)
        #expect(top[0].name == "Food")
        #expect(top[0].amount == 150)
        #expect(top[1].name == "Transport")
        #expect(top[1].amount == 80)
        #expect(top[2].name == "Bills")
        #expect(top[2].amount == 30)
    }

    @Test func reloadHydratesEverythingFromRepositories() async throws {
        let fixture = try TestSupport.makeFixture()
        let seeder = LanaSeeder(context: fixture.context)
        try seeder.seedIfNeeded()

        let category = try #require(
            try await fixture.repositories.category.fetch(byType: .expense).first
        )
        let account = try #require(
            try await fixture.repositories.account.fetchAll().first
        )

        try await fixture.repositories.transaction.create(
            Transaction(
                amount: 200,
                date: Date(),
                type: .expense,
                account: account,
                category: category
            )
        )
        try await fixture.repositories.transaction.create(
            Transaction(
                amount: 1_000,
                date: Date(),
                type: .income,
                account: account,
                category: category
            )
        )

        let viewModel = DashboardViewModel(repositories: fixture.repositories)
        await viewModel.reload()

        #expect(viewModel.monthIncome == 1_000)
        #expect(viewModel.monthExpense == 200)
        #expect(viewModel.monthNet == 800)
        #expect(viewModel.totalBalance == Decimal(800))
        #expect(viewModel.topCategories.count == 1)
        #expect(viewModel.topCategories.first?.amount == 200)
    }
}
