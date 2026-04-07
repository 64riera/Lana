//
//  BudgetAlertServiceTests.swift
//  LanaTests
//
//  Coverage for the alert state machine. We don't assert that
//  notifications were posted (UN center isn't unit-testable
//  ergonomically) — we assert that `lastAlertThreshold` and
//  `lastAlertPeriodKey` advance correctly, which is what determines
//  whether future runs would fire again.
//

import Foundation
import Testing
@testable import Lana

@MainActor
struct BudgetAlertServiceTests {
    private func makeReadyFixture() async throws -> (TestSupport.Fixture, Lana.Category, Account) {
        let fixture = try TestSupport.makeFixture()
        let seeder = LanaSeeder(context: fixture.context)
        try seeder.seedIfNeeded()
        let category = try #require(
            try await fixture.repositories.category.fetch(byType: .expense).first
        )
        let account = try #require(
            try await fixture.repositories.account.fetchAll().first
        )
        return (fixture, category, account)
    }

    @Test func underThresholdLeavesTrackerAlone() async throws {
        let (fixture, category, account) = try await makeReadyFixture()
        let budget = Budget(amount: 1_000, period: .monthly, category: category)
        try await fixture.repositories.budget.create(budget)
        try await fixture.repositories.transaction.create(
            Transaction(amount: 100, type: .expense, account: account, category: category)
        )

        let service = BudgetAlertService(
            repositories: fixture.repositories,
            postAlert: { _, _, _ in }
        )
        let fired = await service.evaluate()
        #expect(fired == 0)

        let updated = try #require(try await fixture.repositories.budget.fetchAll().first)
        #expect(updated.lastAlertThreshold == 0)
    }

    @Test func crossingTo90AdvancesTracker() async throws {
        let (fixture, category, account) = try await makeReadyFixture()
        let budget = Budget(amount: 100, period: .monthly, category: category)
        try await fixture.repositories.budget.create(budget)
        try await fixture.repositories.transaction.create(
            Transaction(amount: 95, type: .expense, account: account, category: category)
        )

        let service = BudgetAlertService(
            repositories: fixture.repositories,
            postAlert: { _, _, _ in }
        )
        _ = await service.evaluate()

        let updated = try #require(try await fixture.repositories.budget.fetchAll().first)
        #expect(updated.lastAlertThreshold == 90)
        #expect(updated.lastAlertPeriodKey.isEmpty == false)
    }

    @Test func secondRunSameThresholdDoesNotRefire() async throws {
        let (fixture, category, account) = try await makeReadyFixture()
        let budget = Budget(amount: 100, period: .monthly, category: category)
        try await fixture.repositories.budget.create(budget)
        try await fixture.repositories.transaction.create(
            Transaction(amount: 95, type: .expense, account: account, category: category)
        )

        let service = BudgetAlertService(
            repositories: fixture.repositories,
            postAlert: { _, _, _ in }
        )
        let firstRun = await service.evaluate()
        let secondRun = await service.evaluate()
        #expect(firstRun == 1)
        #expect(secondRun == 0)
    }

    @Test func disabledThresholdStillBumpsTracker() async throws {
        let (fixture, category, account) = try await makeReadyFixture()
        let budget = Budget(
            amount: 100,
            period: .monthly,
            alertAt75: false,
            alertAt90: false,
            alertAt100: false,
            category: category
        )
        try await fixture.repositories.budget.create(budget)
        try await fixture.repositories.transaction.create(
            Transaction(amount: 80, type: .expense, account: account, category: category)
        )

        let service = BudgetAlertService(
            repositories: fixture.repositories,
            postAlert: { _, _, _ in }
        )
        let fired = await service.evaluate()
        #expect(fired == 0)

        // Tracker advances anyway so future evaluations don't keep
        // re-checking the same threshold.
        let updated = try #require(try await fixture.repositories.budget.fetchAll().first)
        #expect(updated.lastAlertThreshold == 75)
    }
}
