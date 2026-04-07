//
//  BudgetFormViewModelTests.swift
//  LanaTests
//
//  Coverage for the create + edit paths of the budget form.
//

import Foundation
import Testing
@testable import Lana

@MainActor
struct BudgetFormViewModelTests {
    private func makeReadyFixture() throws -> TestSupport.Fixture {
        let fixture = try TestSupport.makeFixture()
        let seeder = LanaSeeder(context: fixture.context)
        try seeder.seedIfNeeded()
        return fixture
    }

    @Test func loadPopulatesExpenseCategories() async throws {
        let fixture = try makeReadyFixture()
        let viewModel = BudgetFormViewModel(repositories: fixture.repositories)
        await viewModel.load()
        #expect(viewModel.expenseCategories.isEmpty == false)
        #expect(viewModel.expenseCategories.allSatisfy { $0.type == .expense })
    }

    @Test func canSaveRequiresAmountAndCategory() async throws {
        let fixture = try makeReadyFixture()
        let viewModel = BudgetFormViewModel(repositories: fixture.repositories)
        await viewModel.load()
        #expect(viewModel.canSave == false)
        viewModel.amountBuffer = "500"
        #expect(viewModel.canSave == false)
        viewModel.selectedCategoryID = viewModel.expenseCategories.first?.id
        #expect(viewModel.canSave == true)
    }

    @Test func saveCreatesPersistedBudget() async throws {
        let fixture = try makeReadyFixture()
        let viewModel = BudgetFormViewModel(repositories: fixture.repositories)
        await viewModel.load()
        viewModel.amountBuffer = "500"
        viewModel.period = .monthly
        viewModel.selectedCategoryID = viewModel.expenseCategories.first?.id

        let saved = await viewModel.save()
        #expect(saved == true)

        let stored = try await fixture.repositories.budget.fetchAll()
        #expect(stored.count == 1)
        #expect(stored.first?.amount == 500)
        #expect(stored.first?.period == .monthly)
        #expect(stored.first?.category != nil)
    }

    @Test func editingResetsAlertTrackerWhenAmountChanges() async throws {
        let fixture = try makeReadyFixture()
        let category = try #require(
            try await fixture.repositories.category.fetch(byType: .expense).first
        )
        let budget = Budget(amount: 100, period: .monthly, category: category)
        budget.lastAlertThreshold = 90
        budget.lastAlertPeriodKey = "2026-04"
        try await fixture.repositories.budget.create(budget)

        let viewModel = BudgetFormViewModel(
            mode: .edit(budget),
            repositories: fixture.repositories
        )
        await viewModel.load()
        viewModel.amountBuffer = "200" // changing the cap
        _ = await viewModel.save()

        let updated = try #require(try await fixture.repositories.budget.fetchAll().first)
        #expect(updated.amount == 200)
        #expect(updated.lastAlertThreshold == 0)
        #expect(updated.lastAlertPeriodKey == "")
    }

    @Test func deleteRemovesEditedBudget() async throws {
        let fixture = try makeReadyFixture()
        let category = try #require(
            try await fixture.repositories.category.fetch(byType: .expense).first
        )
        let budget = Budget(amount: 100, period: .monthly, category: category)
        try await fixture.repositories.budget.create(budget)

        let viewModel = BudgetFormViewModel(
            mode: .edit(budget),
            repositories: fixture.repositories
        )
        let deleted = await viewModel.delete()
        #expect(deleted == true)
        #expect(try await fixture.repositories.budget.fetchAll().isEmpty)
    }
}
