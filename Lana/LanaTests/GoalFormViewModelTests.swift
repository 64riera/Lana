//
//  GoalFormViewModelTests.swift
//  LanaTests
//
//  Coverage for the create / edit / contribute / abandon paths.
//

import Foundation
import Testing
@testable import Lana

@MainActor
struct GoalFormViewModelTests {
    private func makeReadyFixture() throws -> TestSupport.Fixture {
        let fixture = try TestSupport.makeFixture()
        let seeder = LanaSeeder(context: fixture.context)
        try seeder.seedIfNeeded()
        return fixture
    }

    @Test func canSaveRequiresNameAndTarget() async throws {
        let fixture = try makeReadyFixture()
        let viewModel = GoalFormViewModel(repositories: fixture.repositories)
        await viewModel.load()
        #expect(viewModel.canSave == false)

        viewModel.name = "Car"
        viewModel.targetAmountBuffer = "200000"
        #expect(viewModel.canSave == true)
    }

    @Test func saveCreatesPersistedGoal() async throws {
        let fixture = try makeReadyFixture()
        let viewModel = GoalFormViewModel(repositories: fixture.repositories)
        await viewModel.load()
        viewModel.name = "Car"
        viewModel.targetAmountBuffer = "200000"
        viewModel.iconSymbol = "car.fill"

        let saved = await viewModel.save()
        #expect(saved == true)

        let stored = try await fixture.repositories.goal.fetchAll()
        #expect(stored.count == 1)
        #expect(stored.first?.name == "Car")
        #expect(stored.first?.targetAmount == 200_000)
        #expect(stored.first?.iconSymbol == "car.fill")
    }

    @Test func contributeAddsToCurrentAmount() async throws {
        let fixture = try makeReadyFixture()
        let goal = Goal(name: "Car", targetAmount: 200_000)
        try await fixture.repositories.goal.create(goal)

        let viewModel = GoalFormViewModel(
            mode: .edit(goal),
            repositories: fixture.repositories
        )
        viewModel.contributionBuffer = "50000"
        let contributed = await viewModel.contribute()
        #expect(contributed == true)

        let updated = try #require(try await fixture.repositories.goal.fetchAll().first)
        #expect(updated.currentAmount == 50_000)
        #expect(updated.status == .active)
    }

    @Test func contributeAutoCompletesWhenTargetReached() async throws {
        let fixture = try makeReadyFixture()
        let goal = Goal(name: "Fund", targetAmount: 100, currentAmount: 80)
        try await fixture.repositories.goal.create(goal)

        let viewModel = GoalFormViewModel(
            mode: .edit(goal),
            repositories: fixture.repositories
        )
        viewModel.contributionBuffer = "30"
        _ = await viewModel.contribute()

        let updated = try #require(try await fixture.repositories.goal.fetchAll().first)
        #expect(updated.currentAmount == 110)
        #expect(updated.status == .completed)
        #expect(updated.completedAt != nil)
    }

    @Test func abandonMarksGoalAsAbandoned() async throws {
        let fixture = try makeReadyFixture()
        let goal = Goal(name: "Trip", targetAmount: 10_000)
        try await fixture.repositories.goal.create(goal)

        let viewModel = GoalFormViewModel(
            mode: .edit(goal),
            repositories: fixture.repositories
        )
        let abandoned = await viewModel.abandon()
        #expect(abandoned == true)

        let updated = try #require(try await fixture.repositories.goal.fetchAll().first)
        #expect(updated.status == .abandoned)
    }

    @Test func deleteRemovesEditedGoal() async throws {
        let fixture = try makeReadyFixture()
        let goal = Goal(name: "Trip", targetAmount: 10_000)
        try await fixture.repositories.goal.create(goal)

        let viewModel = GoalFormViewModel(
            mode: .edit(goal),
            repositories: fixture.repositories
        )
        let deleted = await viewModel.delete()
        #expect(deleted == true)
        #expect(try await fixture.repositories.goal.fetchAll().isEmpty)
    }
}
