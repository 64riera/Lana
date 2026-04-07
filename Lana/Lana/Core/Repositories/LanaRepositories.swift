//
//  LanaRepositories.swift
//  Lana
//
//  Single bag holding one instance of each repository protocol used
//  by the app. Constructed once at the composition root (`LanaApp`)
//  and propagated through the SwiftUI environment so any view that
//  needs data access reads `@Environment(\.repositories)` instead of
//  reaching for `ModelContext` directly.
//
//  Why a bag and not seven separate environment values:
//   - Adding a new repository is a one-line change here, instead of
//     touching every feature that consumes one of the existing ones.
//   - Tests construct an in-memory bag with the same shape as
//     production, so the wiring is exercised end-to-end.
//   - The bag itself is `Sendable` (every protocol is `Sendable`),
//     so SwiftUI is happy to flow it through the environment.
//

import Foundation
import SwiftData
import SwiftUI

struct LanaRepositories: Sendable {
    let account: any AccountRepository
    let category: any CategoryRepository
    let transaction: any TransactionRepository
    let recurring: any RecurringTransactionRepository
    let budget: any BudgetRepository
    let goal: any GoalRepository
    let debt: any DebtRepository

    /// Wires the local SwiftData implementations against a
    /// `ModelContext`. Use this in production from `LanaApp` and in
    /// tests from a fresh in-memory container.
    @MainActor
    init(context: ModelContext) {
        self.account = LocalAccountRepository(context: context)
        self.category = LocalCategoryRepository(context: context)
        self.transaction = LocalTransactionRepository(context: context)
        self.recurring = LocalRecurringTransactionRepository(context: context)
        self.budget = LocalBudgetRepository(context: context)
        self.goal = LocalGoalRepository(context: context)
        self.debt = LocalDebtRepository(context: context)
    }
}

extension EnvironmentValues {
    /// Bag of repositories injected by the composition root.
    ///
    /// Optional because the SwiftUI environment requires a default
    /// value at the type level and there is no meaningful "default"
    /// repository — features must check for nil or trust that
    /// `LanaApp` has wired them in (which it always has in
    /// production and tests).
    @Entry var repositories: LanaRepositories? = nil
}
