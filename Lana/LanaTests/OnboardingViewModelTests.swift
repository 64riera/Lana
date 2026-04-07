//
//  OnboardingViewModelTests.swift
//  LanaTests
//
//  Covers the state machine and the `finish` commit:
//   - step navigation
//   - finishing updates the seeded cash account in place
//   - finishing recovers when the seeded account is missing
//   - finishing flips the `hasCompletedOnboarding` flag
//

import Foundation
import Testing
@testable import Lana

@MainActor
struct OnboardingViewModelTests {
    /// Helper: build a `UserDefaults` rooted at a fresh suite name so
    /// each test gets an isolated key namespace and tests don't
    /// pollute the developer's real defaults.
    private func makeIsolatedDefaults() -> UserDefaults {
        let suite = "OnboardingTests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        return defaults
    }

    @Test func navigationAdvancesAndGoesBack() {
        let viewModel = OnboardingViewModel(userDefaults: makeIsolatedDefaults())

        #expect(viewModel.step == .welcome)
        viewModel.advance()
        #expect(viewModel.step == .currency)
        viewModel.advance()
        #expect(viewModel.step == .firstAccount)
        viewModel.advance() // no-op past the last step
        #expect(viewModel.step == .firstAccount)

        viewModel.goBack()
        #expect(viewModel.step == .currency)
        viewModel.goBack()
        #expect(viewModel.step == .welcome)
        viewModel.goBack() // no-op before the first step
        #expect(viewModel.step == .welcome)
    }

    @Test func finishUpdatesSeededAccountAndFlipsFlag() async throws {
        let fixture = try TestSupport.makeFixture()
        let defaults = makeIsolatedDefaults()

        // Seeder runs the same flow as production: cash account
        // exists by the time onboarding finishes.
        let seeder = LanaSeeder(context: fixture.context)
        try seeder.seedIfNeeded()

        let viewModel = OnboardingViewModel(userDefaults: defaults)
        viewModel.accountName = "Wallet"
        viewModel.selectedCurrencyCode = "EUR"
        viewModel.initialBalance = 1_234

        await viewModel.finish(repositories: fixture.repositories)

        let accounts = try await fixture.repositories.account.fetchAll()
        #expect(accounts.count == 1)
        let account = try #require(accounts.first)
        #expect(account.name == "Wallet")
        #expect(account.currencyCode == "EUR")
        #expect(account.initialBalance == 1_234)

        #expect(defaults.bool(forKey: OnboardingViewModel.StorageKey.hasCompletedOnboarding))
        #expect(
            defaults.string(forKey: OnboardingViewModel.StorageKey.primaryCurrencyCode) == "EUR"
        )
    }

    @Test func finishCreatesAccountWhenNoneExists() async throws {
        let fixture = try TestSupport.makeFixture()
        let defaults = makeIsolatedDefaults()

        // No seeder run on purpose: simulate the recovery path.
        #expect(try await fixture.repositories.account.fetchAll().isEmpty)

        let viewModel = OnboardingViewModel(userDefaults: defaults)
        viewModel.accountName = "Recovered"
        viewModel.selectedCurrencyCode = "USD"
        viewModel.initialBalance = 50

        await viewModel.finish(repositories: fixture.repositories)

        let accounts = try await fixture.repositories.account.fetchAll()
        #expect(accounts.count == 1)
        let account = try #require(accounts.first)
        #expect(account.name == "Recovered")
        #expect(account.type == .cash)
        #expect(account.currencyCode == "USD")
        #expect(account.initialBalance == 50)

        #expect(defaults.bool(forKey: OnboardingViewModel.StorageKey.hasCompletedOnboarding))
    }

    @Test func finishFallsBackToCashWhenNameIsBlank() async throws {
        let fixture = try TestSupport.makeFixture()
        let defaults = makeIsolatedDefaults()

        let seeder = LanaSeeder(context: fixture.context)
        try seeder.seedIfNeeded()

        let viewModel = OnboardingViewModel(
            userDefaults: defaults,
            defaultAccountName: "Cash"
        )
        viewModel.accountName = "   "
        await viewModel.finish(repositories: fixture.repositories)

        let account = try #require(try await fixture.repositories.account.fetchAll().first)
        #expect(account.name == "Cash")
    }
}
