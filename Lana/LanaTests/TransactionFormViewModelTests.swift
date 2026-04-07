//
//  TransactionFormViewModelTests.swift
//  LanaTests
//
//  Covers the create + edit paths and the validation rules that
//  drive `canSave`.
//

import Foundation
import Testing
@testable import Lana

@MainActor
struct TransactionFormViewModelTests {
    /// Builds a fixture pre-seeded with default categories and a
    /// single cash account, mirroring the post-onboarding state.
    private func makeReadyFixture() throws -> TestSupport.Fixture {
        let fixture = try TestSupport.makeFixture()
        let seeder = LanaSeeder(context: fixture.context)
        try seeder.seedIfNeeded()
        return fixture
    }

    @Test func loadPopulatesCategoriesAndPicksFirstAccount() async throws {
        let fixture = try makeReadyFixture()
        let viewModel = TransactionFormViewModel(repositories: fixture.repositories)

        await viewModel.load()

        #expect(viewModel.allCategories.isEmpty == false)
        #expect(viewModel.allAccounts.isEmpty == false)
        #expect(viewModel.selectedAccountID != nil)
    }

    @Test func canSaveRequiresAmountAccountAndCategoryForExpense() async throws {
        let fixture = try makeReadyFixture()
        let viewModel = TransactionFormViewModel(repositories: fixture.repositories)
        await viewModel.load()

        #expect(viewModel.canSave == false) // no amount, no category yet

        viewModel.amountBuffer = "12.50"
        #expect(viewModel.canSave == false) // still no category

        viewModel.selectedCategoryID = viewModel.categoriesForSelectedType.first?.id
        #expect(viewModel.canSave == true)
    }

    @Test func switchingTypeClearsCategory() async throws {
        let fixture = try makeReadyFixture()
        let viewModel = TransactionFormViewModel(repositories: fixture.repositories)
        await viewModel.load()

        viewModel.selectedCategoryID = viewModel.categoriesForSelectedType.first?.id
        #expect(viewModel.selectedCategoryID != nil)

        viewModel.type = .income
        #expect(viewModel.selectedCategoryID == nil)
    }

    @Test func saveCreatesPersistedTransaction() async throws {
        let fixture = try makeReadyFixture()
        let viewModel = TransactionFormViewModel(repositories: fixture.repositories)
        await viewModel.load()

        viewModel.amountBuffer = "42.00"
        viewModel.selectedCategoryID = viewModel.categoriesForSelectedType.first?.id
        viewModel.notes = "Coffee"

        let saved = await viewModel.save()
        #expect(saved == true)

        let all = try await fixture.repositories.transaction.fetchAll()
        #expect(all.count == 1)
        let transaction = try #require(all.first)
        #expect(transaction.amount == 42)
        #expect(transaction.notes == "Coffee")
        #expect(transaction.type == .expense)
        #expect(transaction.category != nil)
        #expect(transaction.account != nil)
    }

    @Test func editModeUpdatesExistingTransaction() async throws {
        let fixture = try makeReadyFixture()
        let createVM = TransactionFormViewModel(repositories: fixture.repositories)
        await createVM.load()
        createVM.amountBuffer = "10"
        createVM.selectedCategoryID = createVM.categoriesForSelectedType.first?.id
        _ = await createVM.save()

        let original = try #require(try await fixture.repositories.transaction.fetchAll().first)

        let editVM = TransactionFormViewModel(
            mode: .edit(original),
            repositories: fixture.repositories
        )
        await editVM.load()
        #expect(editVM.amountBuffer == "10")
        editVM.amountBuffer = "25.5"
        editVM.notes = "Updated"

        let saved = await editVM.save()
        #expect(saved == true)

        let all = try await fixture.repositories.transaction.fetchAll()
        #expect(all.count == 1)
        let updated = try #require(all.first)
        #expect(updated.amount == Decimal(string: "25.5"))
        #expect(updated.notes == "Updated")
    }

    @Test func deleteRemovesEditedTransaction() async throws {
        let fixture = try makeReadyFixture()
        let createVM = TransactionFormViewModel(repositories: fixture.repositories)
        await createVM.load()
        createVM.amountBuffer = "10"
        createVM.selectedCategoryID = createVM.categoriesForSelectedType.first?.id
        _ = await createVM.save()

        let transaction = try #require(try await fixture.repositories.transaction.fetchAll().first)
        let editVM = TransactionFormViewModel(
            mode: .edit(transaction),
            repositories: fixture.repositories
        )
        let deleted = await editVM.delete()
        #expect(deleted == true)
        #expect(try await fixture.repositories.transaction.fetchAll().isEmpty)
    }

    @Test func transferRequiresDistinctAccounts() async throws {
        let fixture = try makeReadyFixture()
        // Add a second account so transfers have somewhere to go.
        try await fixture.repositories.account.create(
            Account(name: "Bank", type: .debit)
        )

        let viewModel = TransactionFormViewModel(repositories: fixture.repositories)
        await viewModel.load()
        viewModel.type = .transfer
        viewModel.amountBuffer = "100"

        // Same source and destination → not allowed.
        viewModel.transferDestinationID = viewModel.selectedAccountID
        #expect(viewModel.canSave == false)

        // Different destination → allowed and persists with no
        // category but with a transferDestination.
        let other = viewModel.accounts.first { $0.id != viewModel.selectedAccountID }
        viewModel.transferDestinationID = other?.id
        #expect(viewModel.canSave == true)

        let saved = await viewModel.save()
        #expect(saved == true)

        let stored = try #require(try await fixture.repositories.transaction.fetchAll().first)
        #expect(stored.type == .transfer)
        #expect(stored.category == nil)
        #expect(stored.transferDestination != nil)
    }
}

// MARK: - AmountBuffer pure-function tests

@MainActor
struct AmountBufferTests {
    @Test func emptyBufferIsZero() {
        #expect(AmountBuffer.decimal(from: "") == 0)
    }

    @Test func parsesIntegerAndFraction() {
        #expect(AmountBuffer.decimal(from: "42") == 42)
        #expect(AmountBuffer.decimal(from: "12.50") == Decimal(string: "12.50"))
    }

    @Test func trailingDotIsTolerated() {
        #expect(AmountBuffer.decimal(from: "7.") == 7)
    }

    @Test func bufferRoundtripDropsTrailingZero() {
        let value: Decimal = Decimal(string: "12.50")!
        let buffer = AmountBuffer.buffer(from: value)
        #expect(buffer == "12.5")
    }

    @Test func bufferZeroForZeroAmount() {
        #expect(AmountBuffer.buffer(from: 0) == "")
    }
}
