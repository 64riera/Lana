//
//  SeederTests.swift
//  LanaTests
//
//  Verifies that `LanaSeeder` populates the default categories and
//  the default cash account on first launch, and that running it
//  again is a no-op.
//

import Foundation
import Testing
@testable import Lana

@MainActor
struct SeederTests {
    @Test func seedsCategoriesOnFirstRun() async throws {
        let fixture = try TestSupport.makeFixture()
        let categoryRepo = fixture.repositories.category

        #expect(try await categoryRepo.fetchAll().isEmpty)

        let seeder = LanaSeeder(context: fixture.context)
        try seeder.seedIfNeeded()

        let categories = try await categoryRepo.fetchAll()
        #expect(categories.isEmpty == false)
        #expect(categories.allSatisfy { $0.isSystem })

        let expense = try await categoryRepo.fetch(byType: .expense)
        let income = try await categoryRepo.fetch(byType: .income)
        #expect(expense.isEmpty == false)
        #expect(income.isEmpty == false)
    }

    @Test func seedsDefaultAccountOnFirstRun() async throws {
        let fixture = try TestSupport.makeFixture()
        let accountRepo = fixture.repositories.account

        #expect(try await accountRepo.fetchAll().isEmpty)

        let seeder = LanaSeeder(context: fixture.context)
        try seeder.seedIfNeeded()

        let accounts = try await accountRepo.fetchAll()
        #expect(accounts.count == 1)
        #expect(accounts.first?.type == .cash)
    }

    @Test func isIdempotent() async throws {
        let fixture = try TestSupport.makeFixture()
        let categoryRepo = fixture.repositories.category
        let accountRepo = fixture.repositories.account
        let seeder = LanaSeeder(context: fixture.context)

        try seeder.seedIfNeeded()
        let categoriesAfterFirstRun = try await categoryRepo.fetchAll().count
        let accountsAfterFirstRun = try await accountRepo.fetchAll().count

        try seeder.seedIfNeeded()
        try seeder.seedIfNeeded()
        try seeder.seedIfNeeded()

        #expect(try await categoryRepo.fetchAll().count == categoriesAfterFirstRun)
        #expect(try await accountRepo.fetchAll().count == accountsAfterFirstRun)
    }

    @Test func doesNotSeedAccountIfAccountsExist() async throws {
        let fixture = try TestSupport.makeFixture()
        let accountRepo = fixture.repositories.account

        try await accountRepo.create(Account(name: "My account", type: .debit))

        let seeder = LanaSeeder(context: fixture.context)
        try seeder.seedIfNeeded()

        let accounts = try await accountRepo.fetchAll()
        #expect(accounts.count == 1)
        #expect(accounts.first?.name == "My account")
    }
}
