//
//  TransactionsListViewModelTests.swift
//  LanaTests
//
//  Covers the pure grouping helper plus an end-to-end reload that
//  exercises the repository wiring.
//

import Foundation
import Testing
@testable import Lana

@MainActor
struct TransactionsListViewModelTests {
    @Test func groupByDayBucketsByCalendarDay() {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let yesterday = calendar.date(byAdding: .day, value: -1, to: today)!

        let transactions = [
            Transaction(amount: 100, date: today, type: .expense),
            Transaction(amount: 50, date: today.addingTimeInterval(3600), type: .income),
            Transaction(amount: 25, date: yesterday, type: .expense),
        ]

        let groups = TransactionsListViewModel.groupByDay(transactions)
        #expect(groups.count == 2)
        #expect(groups[0].day == today)
        #expect(groups[0].transactions.count == 2)
        #expect(groups[0].expenseTotal == 100)
        #expect(groups[0].incomeTotal == 50)
        #expect(groups[1].day == yesterday)
        #expect(groups[1].expenseTotal == 25)
    }

    @Test func transfersAreNotIncludedInTotals() {
        let today = Calendar.current.startOfDay(for: Date())
        let transactions = [
            Transaction(amount: 100, date: today, type: .expense),
            Transaction(amount: 500, date: today, type: .transfer),
        ]
        let group = TransactionsListViewModel.groupByDay(transactions)[0]
        #expect(group.expenseTotal == 100)
        #expect(group.incomeTotal == 0)
        #expect(group.transactions.count == 2) // still listed
    }

    @Test func reloadHydratesGroupsFromRepository() async throws {
        let fixture = try TestSupport.makeFixture()
        let seeder = LanaSeeder(context: fixture.context)
        try seeder.seedIfNeeded()

        // Insert two transactions on different days.
        let category = try await fixture.repositories.category
            .fetch(byType: .expense).first
        let account = try await fixture.repositories.account.fetchAll().first
        let today = Date()
        let earlier = Calendar.current.date(byAdding: .day, value: -2, to: today)!

        try await fixture.repositories.transaction.create(
            Transaction(
                amount: 12,
                date: today,
                type: .expense,
                account: account,
                category: category
            )
        )
        try await fixture.repositories.transaction.create(
            Transaction(
                amount: 8,
                date: earlier,
                type: .expense,
                account: account,
                category: category
            )
        )

        let viewModel = TransactionsListViewModel(repositories: fixture.repositories)
        await viewModel.reload()
        #expect(viewModel.groups.count == 2)
        #expect(viewModel.groups.first?.expenseTotal == 12)
    }
}
