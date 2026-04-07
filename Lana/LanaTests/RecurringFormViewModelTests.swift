//
//  RecurringFormViewModelTests.swift
//  LanaTests
//
//  Coverage for the create + edit paths and the validation rules
//  driving `canSave`. Notification side effects are not exercised
//  here — `NotificationScheduler` requires UNUserNotificationCenter
//  authorization which we don't want to drag into unit tests.
//

import Foundation
import Testing
@testable import Lana

@MainActor
struct RecurringFormViewModelTests {
    private func makeReadyFixture() throws -> TestSupport.Fixture {
        let fixture = try TestSupport.makeFixture()
        let seeder = LanaSeeder(context: fixture.context)
        try seeder.seedIfNeeded()
        return fixture
    }

    @Test func loadPopulatesReferenceDataAndPicksFirstAccount() async throws {
        let fixture = try makeReadyFixture()
        let viewModel = RecurringFormViewModel(repositories: fixture.repositories)
        await viewModel.load()
        #expect(viewModel.allCategories.isEmpty == false)
        #expect(viewModel.allAccounts.isEmpty == false)
        #expect(viewModel.selectedAccountID != nil)
    }

    @Test func canSaveRequiresAllFields() async throws {
        let fixture = try makeReadyFixture()
        let viewModel = RecurringFormViewModel(repositories: fixture.repositories)
        await viewModel.load()
        #expect(viewModel.canSave == false)

        viewModel.name = "Netflix"
        viewModel.amountBuffer = "219"
        #expect(viewModel.canSave == false) // no category yet

        viewModel.selectedCategoryID = viewModel.categoriesForSelectedType.first?.id
        #expect(viewModel.canSave == true)
    }

    @Test func switchingTypeClearsCategory() async throws {
        let fixture = try makeReadyFixture()
        let viewModel = RecurringFormViewModel(repositories: fixture.repositories)
        await viewModel.load()
        viewModel.selectedCategoryID = viewModel.categoriesForSelectedType.first?.id
        viewModel.type = .income
        #expect(viewModel.selectedCategoryID == nil)
    }

    @Test func saveCreatesPersistedTemplate() async throws {
        let fixture = try makeReadyFixture()
        let viewModel = RecurringFormViewModel(repositories: fixture.repositories)
        await viewModel.load()
        viewModel.name = "Netflix"
        viewModel.amountBuffer = "219"
        viewModel.selectedCategoryID = viewModel.categoriesForSelectedType.first?.id
        viewModel.frequency = .monthly

        let saved = await viewModel.save()
        #expect(saved == true)

        let stored = try await fixture.repositories.recurring.fetchAll()
        #expect(stored.count == 1)
        #expect(stored.first?.name == "Netflix")
        #expect(stored.first?.amount == 219)
        #expect(stored.first?.frequency == .monthly)
    }

    @Test func editModeUpdatesExistingTemplate() async throws {
        let fixture = try makeReadyFixture()
        let createVM = RecurringFormViewModel(repositories: fixture.repositories)
        await createVM.load()
        createVM.name = "Netflix"
        createVM.amountBuffer = "219"
        createVM.selectedCategoryID = createVM.categoriesForSelectedType.first?.id
        _ = await createVM.save()

        let template = try #require(try await fixture.repositories.recurring.fetchAll().first)
        let editVM = RecurringFormViewModel(
            mode: .edit(template),
            repositories: fixture.repositories
        )
        await editVM.load()
        editVM.amountBuffer = "299"
        editVM.isPaused = true
        let saved = await editVM.save()
        #expect(saved == true)

        let updated = try #require(try await fixture.repositories.recurring.fetchAll().first)
        #expect(updated.amount == 299)
        #expect(updated.isPaused == true)
    }

    @Test func deleteRemovesEditedTemplate() async throws {
        let fixture = try makeReadyFixture()
        let createVM = RecurringFormViewModel(repositories: fixture.repositories)
        await createVM.load()
        createVM.name = "Netflix"
        createVM.amountBuffer = "219"
        createVM.selectedCategoryID = createVM.categoriesForSelectedType.first?.id
        _ = await createVM.save()

        let template = try #require(try await fixture.repositories.recurring.fetchAll().first)
        let editVM = RecurringFormViewModel(
            mode: .edit(template),
            repositories: fixture.repositories
        )
        let deleted = await editVM.delete()
        #expect(deleted == true)
        #expect(try await fixture.repositories.recurring.fetchAll().isEmpty)
    }
}
