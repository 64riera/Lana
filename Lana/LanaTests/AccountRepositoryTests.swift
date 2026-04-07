//
//  AccountRepositoryTests.swift
//  LanaTests
//
//  CRUD coverage for `LocalAccountRepository`, plus the manual
//  cascade-delete behavior (deleting an account also wipes its
//  transactions).
//

import Foundation
import Testing
@testable import Lana

@MainActor
struct AccountRepositoryTests {
    @Test func createAndFetchAll() async throws {
        let fixture = try TestSupport.makeFixture()
        let repo = fixture.repositories.account

        try await repo.create(Account(name: "Cash", type: .cash))
        try await repo.create(Account(name: "Debit", type: .debit))

        let all = try await repo.fetchAll()
        #expect(all.count == 2)
    }

    @Test func fetchByID() async throws {
        let fixture = try TestSupport.makeFixture()
        let repo = fixture.repositories.account

        let account = Account(name: "Cash", type: .cash)
        try await repo.create(account)

        let fetched = try await repo.fetch(byID: account.id)
        #expect(fetched?.id == account.id)
        #expect(fetched?.name == "Cash")
    }

    @Test func fetchByIDReturnsNilWhenMissing() async throws {
        let fixture = try TestSupport.makeFixture()
        let fetched = try await fixture.repositories.account.fetch(byID: UUID())
        #expect(fetched == nil)
    }

    @Test func update() async throws {
        let fixture = try TestSupport.makeFixture()
        let repo = fixture.repositories.account

        let account = Account(name: "Cash", type: .cash, initialBalance: 100)
        try await repo.create(account)

        account.name = "Wallet"
        account.initialBalance = 250
        try await repo.update(account)

        let fetched = try await repo.fetch(byID: account.id)
        #expect(fetched?.name == "Wallet")
        #expect(fetched?.initialBalance == 250)
    }

    @Test func delete() async throws {
        let fixture = try TestSupport.makeFixture()
        let repo = fixture.repositories.account

        let account = Account(name: "Cash", type: .cash)
        try await repo.create(account)
        try await repo.delete(account)

        #expect(try await repo.fetchAll().isEmpty)
    }

    @Test func fetchActiveExcludesArchived() async throws {
        let fixture = try TestSupport.makeFixture()
        let repo = fixture.repositories.account

        try await repo.create(Account(name: "Cash", type: .cash))
        let archived = Account(name: "Old", type: .savings)
        archived.isArchived = true
        try await repo.create(archived)

        let active = try await repo.fetchActive()
        #expect(active.count == 1)
        #expect(active.first?.name == "Cash")
    }

    @Test func deleteCascadesToTransactions() async throws {
        let fixture = try TestSupport.makeFixture()
        let accountRepo = fixture.repositories.account
        let transactionRepo = fixture.repositories.transaction

        let account = Account(name: "Cash", type: .cash)
        try await accountRepo.create(account)

        try await transactionRepo.create(
            Transaction(amount: 100, type: .expense, account: account)
        )
        try await transactionRepo.create(
            Transaction(amount: 50, type: .expense, account: account)
        )

        try await accountRepo.delete(account)

        let remainingTransactions = try await transactionRepo.fetchAll()
        #expect(remainingTransactions.isEmpty)
    }
}
