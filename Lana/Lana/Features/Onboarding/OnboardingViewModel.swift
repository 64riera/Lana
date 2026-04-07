//
//  OnboardingViewModel.swift
//  Lana
//
//  State machine for the first-launch flow. Holds the user's choices
//  across the welcome → currency → first-account steps and commits
//  them on `finish()`.
//
//  Why a single view model instead of one per step:
//   - The state is small and the steps are sequential, not concurrent.
//     A shared model lets each step bind directly to its slice without
//     prop-drilling four `@Binding`s through three views.
//   - Finishing must atomically update the seeded account, persist
//     the chosen currency, and flip the onboarding flag — easier to
//     reason about as one method on one type.
//
//  The view model owns the `UserDefaults` write for the
//  `hasCompletedOnboarding` flag. The root view reads the same key
//  via `@AppStorage`, so SwiftUI re-evaluates and swaps screens
//  automatically when this method completes.
//

import Foundation
import OSLog

@MainActor
@Observable
final class OnboardingViewModel {
    /// Linear position in the flow. Each step is a single view; the
    /// flow container switches on this value.
    enum Step: Equatable {
        case welcome
        case currency
        case firstAccount
    }

    /// Stable keys shared between this view model and the root view's
    /// `@AppStorage` reads. Centralized so future code that needs the
    /// same value finds it via autocomplete on `OnboardingViewModel`.
    enum StorageKey {
        static let hasCompletedOnboarding = "hasCompletedOnboarding"
        static let primaryCurrencyCode = "primaryCurrencyCode"
    }

    private(set) var step: Step = .welcome

    /// ISO 4217 code (e.g. "USD", "MXN", "EUR"). Initialized from the
    /// device locale so the picker opens with a sensible default.
    var selectedCurrencyCode: String

    /// Editable name for the seeded cash account. Pre-filled with a
    /// localized "Cash" so users who tap straight through still get
    /// a usable label.
    var accountName: String

    /// Initial balance for the first account. `Decimal` to match the
    /// model field — money never touches `Double` in Lana.
    var initialBalance: Decimal = 0

    /// Set while `finish()` is in flight so the UI can disable the
    /// continue button and avoid double-submits.
    private(set) var isFinishing: Bool = false

    private let userDefaults: UserDefaults
    private let defaultAccountName: String

    init(
        userDefaults: UserDefaults = .standard,
        defaultAccountName: String = String(localized: "Cash")
    ) {
        self.userDefaults = userDefaults
        self.defaultAccountName = defaultAccountName
        self.accountName = defaultAccountName
        self.selectedCurrencyCode = Locale.current.currency?.identifier ?? "USD"
    }

    // MARK: - Navigation

    func advance() {
        switch step {
        case .welcome: step = .currency
        case .currency: step = .firstAccount
        case .firstAccount: break
        }
    }

    func goBack() {
        switch step {
        case .welcome: break
        case .currency: step = .welcome
        case .firstAccount: step = .currency
        }
    }

    // MARK: - Finish

    /// Commits the user's choices and marks onboarding complete.
    ///
    /// Updates the cash account that the seeder created on first
    /// launch (in place — there is exactly one account at this point)
    /// with the chosen name, currency and starting balance. If for
    /// some reason the seeded account is missing (e.g. a dev wiped
    /// the store mid-flow), creates one to recover gracefully.
    ///
    /// On success, persists the primary currency code and flips the
    /// `hasCompletedOnboarding` flag, which causes the root view to
    /// swap from this flow to the main app.
    func finish(repositories: LanaRepositories) async {
        guard !isFinishing else { return }
        isFinishing = true
        defer { isFinishing = false }

        let logger = Logger(subsystem: "sergio.Lana", category: "onboarding")
        let trimmedName = accountName.trimmingCharacters(in: .whitespacesAndNewlines)
        let finalName = trimmedName.isEmpty ? defaultAccountName : trimmedName

        do {
            let existing = try await repositories.account.fetchAll()
            if let account = existing.first {
                account.name = finalName
                account.currencyCode = selectedCurrencyCode
                account.initialBalance = initialBalance
                try await repositories.account.update(account)
            } else {
                let account = Account(
                    name: finalName,
                    type: .cash,
                    currencyCode: selectedCurrencyCode,
                    initialBalance: initialBalance,
                    iconSymbol: "banknote.fill"
                )
                try await repositories.account.create(account)
            }

            userDefaults.set(selectedCurrencyCode, forKey: StorageKey.primaryCurrencyCode)
            userDefaults.set(true, forKey: StorageKey.hasCompletedOnboarding)
        } catch {
            // Surfacing this to the user requires an error UI we
            // don't have yet (Fase 11 — error states). For now log
            // and leave the flow on its current step so the user can
            // retry; they will not be silently dropped into an empty
            // app.
            logger.error("Onboarding finish failed: \(String(reflecting: error), privacy: .public)")
        }
    }
}
