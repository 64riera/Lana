//
//  BudgetFormViewModel.swift
//  Lana
//
//  Backs the create- and edit-budget sheets. Same `Mode` pattern as
//  the transaction and recurring forms.
//
//  Categories shown in the picker are limited to expense
//  categories — income categories never have budgets in Lana.
//

import Foundation
import OSLog

@MainActor
@Observable
final class BudgetFormViewModel {
    enum Mode {
        case create
        case edit(Budget)
    }

    // MARK: - Form fields

    var amountBuffer: String = ""
    var period: BudgetPeriod = .monthly
    var selectedCategoryID: UUID?
    var alertAt75: Bool = true
    var alertAt90: Bool = true
    var alertAt100: Bool = true
    var notes: String = ""

    // MARK: - Loaded reference data

    private(set) var expenseCategories: [Category] = []
    var amount: Decimal { AmountBuffer.decimal(from: amountBuffer) }

    var canSave: Bool {
        amount > 0 && selectedCategoryID != nil
    }

    private(set) var isSaving: Bool = false
    private(set) var loadError: Error?

    let mode: Mode
    private let repositories: LanaRepositories
    private let logger = Logger(subsystem: "sergio.Lana", category: "budgetForm")

    init(mode: Mode = .create, repositories: LanaRepositories) {
        self.mode = mode
        self.repositories = repositories

        if case let .edit(budget) = mode {
            self.amountBuffer = AmountBuffer.buffer(from: budget.amount)
            self.period = budget.period
            self.selectedCategoryID = budget.category?.id
            self.alertAt75 = budget.alertAt75
            self.alertAt90 = budget.alertAt90
            self.alertAt100 = budget.alertAt100
            self.notes = budget.notes
        }
    }

    func load() async {
        do {
            expenseCategories = try await repositories.category.fetch(byType: .expense)
        } catch {
            loadError = error
            logger.error("Failed to load form references: \(String(reflecting: error), privacy: .public)")
        }
    }

    @discardableResult
    func save() async -> Bool {
        guard canSave, !isSaving else { return false }
        isSaving = true
        defer { isSaving = false }

        let category = expenseCategories.first { $0.id == selectedCategoryID }

        do {
            switch mode {
            case .create:
                let budget = Budget(
                    amount: amount,
                    period: period,
                    alertAt75: alertAt75,
                    alertAt90: alertAt90,
                    alertAt100: alertAt100,
                    notes: notes,
                    category: category
                )
                try await repositories.budget.create(budget)
            case let .edit(budget):
                let originalAmount = budget.amount
                let originalPeriod = budget.period
                budget.amount = amount
                budget.period = period
                budget.alertAt75 = alertAt75
                budget.alertAt90 = alertAt90
                budget.alertAt100 = alertAt100
                budget.notes = notes
                budget.category = category
                // If the cap or window changed, reset the alert
                // tracker so the user can be reminded again under
                // the new shape of the budget.
                if originalAmount != amount || originalPeriod != period {
                    budget.lastAlertThreshold = 0
                    budget.lastAlertPeriodKey = ""
                }
                try await repositories.budget.update(budget)
            }
            return true
        } catch {
            logger.error("Failed to save budget: \(String(reflecting: error), privacy: .public)")
            return false
        }
    }

    @discardableResult
    func delete() async -> Bool {
        guard case let .edit(budget) = mode else { return false }
        do {
            try await repositories.budget.delete(budget)
            return true
        } catch {
            logger.error("Failed to delete budget: \(String(reflecting: error), privacy: .public)")
            return false
        }
    }
}
