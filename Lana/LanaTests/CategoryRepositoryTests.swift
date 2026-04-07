//
//  CategoryRepositoryTests.swift
//  LanaTests
//

import Foundation
import Testing
@testable import Lana

@MainActor
struct CategoryRepositoryTests {
    @Test func createAndFetchAll() async throws {
        let fixture = try TestSupport.makeFixture()
        let repo = fixture.repositories.category

        try await repo.create(Category(name: "Food", type: .expense))
        try await repo.create(Category(name: "Salary", type: .income))

        #expect(try await repo.fetchAll().count == 2)
    }

    @Test func fetchByType() async throws {
        let fixture = try TestSupport.makeFixture()
        let repo = fixture.repositories.category

        try await repo.create(Category(name: "Food", type: .expense))
        try await repo.create(Category(name: "Transport", type: .expense))
        try await repo.create(Category(name: "Salary", type: .income))

        let expenseCategories = try await repo.fetch(byType: .expense)
        #expect(expenseCategories.count == 2)
        #expect(expenseCategories.allSatisfy { $0.type == .expense })

        let incomeCategories = try await repo.fetch(byType: .income)
        #expect(incomeCategories.count == 1)
        #expect(incomeCategories.first?.name == "Salary")
    }

    @Test func update() async throws {
        let fixture = try TestSupport.makeFixture()
        let repo = fixture.repositories.category

        let category = Category(name: "Food", type: .expense)
        try await repo.create(category)

        category.name = "Groceries"
        try await repo.update(category)

        let fetched = try await repo.fetch(byID: category.id)
        #expect(fetched?.name == "Groceries")
    }

    @Test func delete() async throws {
        let fixture = try TestSupport.makeFixture()
        let repo = fixture.repositories.category

        let category = Category(name: "Food", type: .expense)
        try await repo.create(category)
        try await repo.delete(category)

        #expect(try await repo.fetchAll().isEmpty)
    }

    @Test func deleteNullifiesTransactionCategory() async throws {
        let fixture = try TestSupport.makeFixture()
        let categoryRepo = fixture.repositories.category
        let transactionRepo = fixture.repositories.transaction

        let category = Category(name: "Food", type: .expense)
        try await categoryRepo.create(category)

        let transaction = Transaction(amount: 100, type: .expense, category: category)
        try await transactionRepo.create(transaction)

        try await categoryRepo.delete(category)

        let fetched = try await transactionRepo.fetch(byID: transaction.id)
        #expect(fetched != nil)
        #expect(fetched?.category == nil)
    }
}
