//
//  RecurringTransactionRepositoryTests.swift
//  LanaTests
//

import Foundation
import Testing
@testable import Lana

@MainActor
struct RecurringTransactionRepositoryTests {
    @Test func createAndFetchAll() async throws {
        let fixture = try TestSupport.makeFixture()
        let repo = fixture.repositories.recurring

        try await repo.create(
            RecurringTransaction(
                name: "Netflix",
                amount: 219,
                type: .expense,
                frequency: .monthly,
                nextDueDate: Date()
            )
        )

        let all = try await repo.fetchAll()
        #expect(all.count == 1)
        #expect(all.first?.name == "Netflix")
    }

    @Test func update() async throws {
        let fixture = try TestSupport.makeFixture()
        let repo = fixture.repositories.recurring

        let template = RecurringTransaction(
            name: "Netflix",
            amount: 219,
            type: .expense,
            frequency: .monthly,
            nextDueDate: Date()
        )
        try await repo.create(template)

        template.amount = 249
        try await repo.update(template)

        let fetched = try await repo.fetch(byID: template.id)
        #expect(fetched?.amount == 249)
    }

    @Test func delete() async throws {
        let fixture = try TestSupport.makeFixture()
        let repo = fixture.repositories.recurring

        let template = RecurringTransaction(
            name: "Netflix",
            amount: 219,
            type: .expense,
            frequency: .monthly,
            nextDueDate: Date()
        )
        try await repo.create(template)
        try await repo.delete(template)

        #expect(try await repo.fetchAll().isEmpty)
    }

    @Test func fetchActiveExcludesPaused() async throws {
        let fixture = try TestSupport.makeFixture()
        let repo = fixture.repositories.recurring

        try await repo.create(
            RecurringTransaction(
                name: "Netflix",
                amount: 219,
                type: .expense,
                frequency: .monthly,
                nextDueDate: Date()
            )
        )
        let paused = RecurringTransaction(
            name: "Old gym",
            amount: 500,
            type: .expense,
            frequency: .monthly,
            nextDueDate: Date(),
            isPaused: true
        )
        try await repo.create(paused)

        let active = try await repo.fetchActive()
        #expect(active.count == 1)
        #expect(active.first?.name == "Netflix")
    }
}
