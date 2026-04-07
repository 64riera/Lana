//
//  BudgetRepositoryTests.swift
//  LanaTests
//

import Foundation
import Testing
@testable import Lana

@MainActor
struct BudgetRepositoryTests {
    @Test func createAndFetchAll() async throws {
        let fixture = try TestSupport.makeFixture()
        let repo = fixture.repositories.budget

        try await repo.create(Budget(amount: 5000, period: .monthly))
        let all = try await repo.fetchAll()
        #expect(all.count == 1)
        #expect(all.first?.amount == 5000)
    }

    @Test func update() async throws {
        let fixture = try TestSupport.makeFixture()
        let repo = fixture.repositories.budget

        let budget = Budget(amount: 5000, period: .monthly)
        try await repo.create(budget)

        budget.amount = 6000
        try await repo.update(budget)

        let fetched = try await repo.fetch(byID: budget.id)
        #expect(fetched?.amount == 6000)
    }

    @Test func delete() async throws {
        let fixture = try TestSupport.makeFixture()
        let repo = fixture.repositories.budget

        let budget = Budget(amount: 5000)
        try await repo.create(budget)
        try await repo.delete(budget)

        #expect(try await repo.fetchAll().isEmpty)
    }

    @Test func fetchByCategory() async throws {
        let fixture = try TestSupport.makeFixture()
        let categoryRepo = fixture.repositories.category
        let budgetRepo = fixture.repositories.budget

        let food = Category(name: "Food", type: .expense)
        let transport = Category(name: "Transport", type: .expense)
        try await categoryRepo.create(food)
        try await categoryRepo.create(transport)

        try await budgetRepo.create(Budget(amount: 5000, category: food))
        try await budgetRepo.create(Budget(amount: 3000, category: food))
        try await budgetRepo.create(Budget(amount: 1500, category: transport))

        let foodBudgets = try await budgetRepo.fetch(forCategory: food.id)
        #expect(foodBudgets.count == 2)
        #expect(foodBudgets.allSatisfy { $0.category?.id == food.id })
    }
}
