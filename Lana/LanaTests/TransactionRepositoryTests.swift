//
//  TransactionRepositoryTests.swift
//  LanaTests
//

import Foundation
import Testing
@testable import Lana

@MainActor
struct TransactionRepositoryTests {
    @Test func createAndFetchAll() async throws {
        let fixture = try TestSupport.makeFixture()
        let repo = fixture.repositories.transaction

        try await repo.create(Transaction(amount: 100, type: .expense))
        try await repo.create(Transaction(amount: 50, type: .income))

        #expect(try await repo.fetchAll().count == 2)
    }

    @Test func fetchByID() async throws {
        let fixture = try TestSupport.makeFixture()
        let repo = fixture.repositories.transaction

        let transaction = Transaction(amount: 100, type: .expense)
        try await repo.create(transaction)

        let fetched = try await repo.fetch(byID: transaction.id)
        #expect(fetched?.id == transaction.id)
        #expect(fetched?.amount == 100)
    }

    @Test func update() async throws {
        let fixture = try TestSupport.makeFixture()
        let repo = fixture.repositories.transaction

        let transaction = Transaction(amount: 100, type: .expense, notes: "Original")
        try await repo.create(transaction)

        let originalUpdatedAt = transaction.updatedAt
        try await Task.sleep(for: .milliseconds(20))

        transaction.amount = 150
        transaction.notes = "Edited"
        try await repo.update(transaction)

        let fetched = try await repo.fetch(byID: transaction.id)
        #expect(fetched?.amount == 150)
        #expect(fetched?.notes == "Edited")
        #expect(fetched?.updatedAt ?? Date.distantPast > originalUpdatedAt)
    }

    @Test func delete() async throws {
        let fixture = try TestSupport.makeFixture()
        let repo = fixture.repositories.transaction

        let transaction = Transaction(amount: 100, type: .expense)
        try await repo.create(transaction)
        try await repo.delete(transaction)

        #expect(try await repo.fetchAll().isEmpty)
    }

    @Test func fetchInDateRange() async throws {
        let fixture = try TestSupport.makeFixture()
        let repo = fixture.repositories.transaction

        let calendar = Calendar.current
        let now = Date()
        let yesterday = calendar.date(byAdding: .day, value: -1, to: now)!
        let lastWeek = calendar.date(byAdding: .day, value: -7, to: now)!
        let lastMonth = calendar.date(byAdding: .day, value: -30, to: now)!

        try await repo.create(Transaction(amount: 1, date: now, type: .expense))
        try await repo.create(Transaction(amount: 2, date: yesterday, type: .expense))
        try await repo.create(Transaction(amount: 3, date: lastWeek, type: .expense))
        try await repo.create(Transaction(amount: 4, date: lastMonth, type: .expense))

        let lastTwoDays = try await repo.fetch(in: yesterday...now)
        #expect(lastTwoDays.count == 2)

        let lastTenDays = try await repo.fetch(
            in: calendar.date(byAdding: .day, value: -10, to: now)!...now
        )
        #expect(lastTenDays.count == 3)
    }

    @Test func fetchByAccount() async throws {
        let fixture = try TestSupport.makeFixture()
        let accountRepo = fixture.repositories.account
        let transactionRepo = fixture.repositories.transaction

        let cash = Account(name: "Cash", type: .cash)
        let debit = Account(name: "Debit", type: .debit)
        try await accountRepo.create(cash)
        try await accountRepo.create(debit)

        try await transactionRepo.create(
            Transaction(amount: 10, type: .expense, account: cash)
        )
        try await transactionRepo.create(
            Transaction(amount: 20, type: .expense, account: cash)
        )
        try await transactionRepo.create(
            Transaction(amount: 30, type: .expense, account: debit)
        )

        let cashTransactions = try await transactionRepo.fetch(forAccount: cash.id)
        #expect(cashTransactions.count == 2)
        #expect(cashTransactions.allSatisfy { $0.account?.id == cash.id })

        let debitTransactions = try await transactionRepo.fetch(forAccount: debit.id)
        #expect(debitTransactions.count == 1)
    }

    @Test func fetchAllSortedByDateDescending() async throws {
        let fixture = try TestSupport.makeFixture()
        let repo = fixture.repositories.transaction

        let calendar = Calendar.current
        let now = Date()
        try await repo.create(
            Transaction(
                amount: 1,
                date: calendar.date(byAdding: .day, value: -2, to: now)!,
                type: .expense
            )
        )
        try await repo.create(Transaction(amount: 2, date: now, type: .expense))
        try await repo.create(
            Transaction(
                amount: 3,
                date: calendar.date(byAdding: .day, value: -1, to: now)!,
                type: .expense
            )
        )

        let all = try await repo.fetchAll()
        #expect(all.count == 3)
        #expect(all[0].amount == 2)
        #expect(all[1].amount == 3)
        #expect(all[2].amount == 1)
    }
}
