//
//  DebtRepositoryTests.swift
//  LanaTests
//

import Foundation
import Testing
@testable import Lana

@MainActor
struct DebtRepositoryTests {
    @Test func createAndFetchAll() async throws {
        let fixture = try TestSupport.makeFixture()
        let repo = fixture.repositories.debt

        try await repo.create(
            Debt(name: "Credit card", principal: 50_000, currentBalance: 12_000)
        )

        let all = try await repo.fetchAll()
        #expect(all.count == 1)
        #expect(all.first?.name == "Credit card")
    }

    @Test func update() async throws {
        let fixture = try TestSupport.makeFixture()
        let repo = fixture.repositories.debt

        let debt = Debt(name: "Credit card", principal: 50_000, currentBalance: 12_000)
        try await repo.create(debt)

        debt.currentBalance = 8_000
        try await repo.update(debt)

        let fetched = try await repo.fetch(byID: debt.id)
        #expect(fetched?.currentBalance == 8_000)
    }

    @Test func delete() async throws {
        let fixture = try TestSupport.makeFixture()
        let repo = fixture.repositories.debt

        let debt = Debt(name: "Credit card", principal: 50_000, currentBalance: 12_000)
        try await repo.create(debt)
        try await repo.delete(debt)

        #expect(try await repo.fetchAll().isEmpty)
    }

    @Test func fetchActiveExcludesPaidOff() async throws {
        let fixture = try TestSupport.makeFixture()
        let repo = fixture.repositories.debt

        try await repo.create(
            Debt(name: "Credit card", principal: 50_000, currentBalance: 12_000)
        )
        let paidOff = Debt(name: "Old loan", principal: 10_000, currentBalance: 0)
        paidOff.paidOffAt = Date()
        try await repo.create(paidOff)

        let active = try await repo.fetchActive()
        #expect(active.count == 1)
        #expect(active.first?.name == "Credit card")
    }
}
