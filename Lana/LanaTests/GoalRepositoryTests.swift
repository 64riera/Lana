//
//  GoalRepositoryTests.swift
//  LanaTests
//

import Foundation
import Testing
@testable import Lana

@MainActor
struct GoalRepositoryTests {
    @Test func createAndFetchAll() async throws {
        let fixture = try TestSupport.makeFixture()
        let repo = fixture.repositories.goal

        try await repo.create(Goal(name: "Car", targetAmount: 200_000))

        let all = try await repo.fetchAll()
        #expect(all.count == 1)
        #expect(all.first?.name == "Car")
    }

    @Test func update() async throws {
        let fixture = try TestSupport.makeFixture()
        let repo = fixture.repositories.goal

        let goal = Goal(name: "Car", targetAmount: 200_000)
        try await repo.create(goal)

        goal.currentAmount = 50_000
        try await repo.update(goal)

        let fetched = try await repo.fetch(byID: goal.id)
        #expect(fetched?.currentAmount == 50_000)
    }

    @Test func delete() async throws {
        let fixture = try TestSupport.makeFixture()
        let repo = fixture.repositories.goal

        let goal = Goal(name: "Car", targetAmount: 200_000)
        try await repo.create(goal)
        try await repo.delete(goal)

        #expect(try await repo.fetchAll().isEmpty)
    }

    @Test func fetchActiveExcludesCompletedAndAbandoned() async throws {
        let fixture = try TestSupport.makeFixture()
        let repo = fixture.repositories.goal

        try await repo.create(Goal(name: "Car", targetAmount: 200_000, status: .active))
        try await repo.create(
            Goal(name: "Bike", targetAmount: 30_000, status: .completed)
        )
        try await repo.create(
            Goal(name: "Trip", targetAmount: 50_000, status: .abandoned)
        )

        let active = try await repo.fetchActive()
        #expect(active.count == 1)
        #expect(active.first?.name == "Car")
    }
}
