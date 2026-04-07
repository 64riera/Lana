//
//  RecurrenceEngineTests.swift
//  LanaTests
//
//  Pure-function tests for the recurrence engine. Builds templates
//  in memory (no SwiftData) and asserts on the engine output.
//

import Foundation
import Testing
@testable import Lana

@MainActor
struct RecurrenceEngineTests {
    private let calendar = Calendar(identifier: .gregorian)

    private func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        var components = DateComponents()
        components.year = year
        components.month = month
        components.day = day
        return calendar.date(from: components)!
    }

    @Test func pausedTemplateGeneratesNothing() {
        let template = RecurringTransaction(
            name: "Netflix",
            amount: 219,
            type: .expense,
            frequency: .monthly,
            nextDueDate: date(2026, 1, 1),
            isPaused: true
        )

        let result = RecurrenceEngine.materialize(
            templates: [template],
            now: date(2026, 12, 1),
            calendar: calendar
        )
        #expect(result.newTransactions.isEmpty)
        #expect(result.updatedTemplates.isEmpty)
        #expect(template.nextDueDate == date(2026, 1, 1))
    }

    @Test func futureTemplateGeneratesNothing() {
        let template = RecurringTransaction(
            name: "Salary",
            amount: 5_000,
            type: .income,
            frequency: .monthly,
            nextDueDate: date(2026, 6, 1)
        )

        let result = RecurrenceEngine.materialize(
            templates: [template],
            now: date(2026, 4, 7),
            calendar: calendar
        )
        #expect(result.newTransactions.isEmpty)
        #expect(template.nextDueDate == date(2026, 6, 1))
    }

    @Test func singleDuePeriodGeneratesOneTransaction() {
        let template = RecurringTransaction(
            name: "Netflix",
            amount: 219,
            type: .expense,
            frequency: .monthly,
            nextDueDate: date(2026, 4, 1)
        )

        let result = RecurrenceEngine.materialize(
            templates: [template],
            now: date(2026, 4, 7),
            calendar: calendar
        )
        #expect(result.newTransactions.count == 1)
        #expect(result.newTransactions.first?.amount == 219)
        #expect(result.newTransactions.first?.date == date(2026, 4, 1))
        #expect(template.nextDueDate == date(2026, 5, 1))
        #expect(template.lastGeneratedDate == date(2026, 4, 1))
    }

    @Test func multiplePastDuePeriodsAllGenerated() {
        let template = RecurringTransaction(
            name: "Daily coffee",
            amount: 50,
            type: .expense,
            frequency: .daily,
            nextDueDate: date(2026, 4, 1)
        )

        let result = RecurrenceEngine.materialize(
            templates: [template],
            now: date(2026, 4, 5),
            calendar: calendar
        )
        // Generates for Apr 1, 2, 3, 4, 5 → 5 transactions.
        #expect(result.newTransactions.count == 5)
        #expect(template.nextDueDate == date(2026, 4, 6))
    }

    @Test func endDateStopsGeneration() {
        let template = RecurringTransaction(
            name: "Trial",
            amount: 100,
            type: .expense,
            frequency: .weekly,
            nextDueDate: date(2026, 4, 1),
            endDate: date(2026, 4, 14)
        )

        let result = RecurrenceEngine.materialize(
            templates: [template],
            now: date(2026, 6, 1),
            calendar: calendar
        )
        // Apr 1, Apr 8 are within the end date; Apr 15 is past it.
        #expect(result.newTransactions.count == 2)
    }

    @Test func nextDateAdvancesByFrequency() {
        let start = date(2026, 4, 1)
        #expect(
            RecurrenceEngine.nextDate(after: start, frequency: .daily, calendar: calendar)
                == date(2026, 4, 2)
        )
        #expect(
            RecurrenceEngine.nextDate(after: start, frequency: .weekly, calendar: calendar)
                == date(2026, 4, 8)
        )
        #expect(
            RecurrenceEngine.nextDate(after: start, frequency: .biweekly, calendar: calendar)
                == date(2026, 4, 15)
        )
        #expect(
            RecurrenceEngine.nextDate(after: start, frequency: .monthly, calendar: calendar)
                == date(2026, 5, 1)
        )
        #expect(
            RecurrenceEngine.nextDate(after: start, frequency: .yearly, calendar: calendar)
                == date(2027, 4, 1)
        )
    }

    @Test func runnerPersistsGeneratedTransactions() async throws {
        let fixture = try TestSupport.makeFixture()
        let seeder = LanaSeeder(context: fixture.context)
        try seeder.seedIfNeeded()

        let category = try #require(
            try await fixture.repositories.category.fetch(byType: .expense).first
        )
        let account = try #require(
            try await fixture.repositories.account.fetchAll().first
        )
        let template = RecurringTransaction(
            name: "Netflix",
            amount: 219,
            type: .expense,
            frequency: .monthly,
            nextDueDate: date(2026, 4, 1),
            account: account,
            category: category
        )
        try await fixture.repositories.recurring.create(template)

        let runner = RecurrenceEngineRunner(repositories: fixture.repositories)
        let count = await runner.run(now: date(2026, 4, 10))
        #expect(count == 1)

        let stored = try await fixture.repositories.transaction.fetchAll()
        #expect(stored.count == 1)
        #expect(stored.first?.amount == 219)
        #expect(stored.first?.generatedFrom?.id == template.id)

        let updatedTemplate = try await fixture.repositories.recurring.fetch(byID: template.id)
        #expect(updatedTemplate?.nextDueDate == date(2026, 5, 1))
    }
}

// MARK: - Monthly equivalent helper

@MainActor
struct RecurringMonthlyEquivalentTests {
    @Test func monthlyEquivalentSumsByFrequency() {
        let monthly = RecurringTransaction(
            name: "Rent",
            amount: 10_000,
            type: .expense,
            frequency: .monthly,
            nextDueDate: Date()
        )
        let weekly = RecurringTransaction(
            name: "Groceries",
            amount: 500,
            type: .expense,
            frequency: .weekly,
            nextDueDate: Date()
        )
        let yearly = RecurringTransaction(
            name: "Domain",
            amount: 1_200,
            type: .expense,
            frequency: .yearly,
            nextDueDate: Date()
        )

        let total = RecurringListViewModel.monthlyEquivalent([monthly, weekly, yearly])
        // 10 000 + (500 * 4.33) + (1 200 * 0.0833) ≈ 12 264.96
        let expected = Decimal(10_000)
            + Decimal(500) * Decimal(string: "4.33")!
            + Decimal(1_200) * Decimal(string: "0.0833")!
        #expect(total == expected)
    }
}
