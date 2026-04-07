//
//  RecurringFormViewModel.swift
//  Lana
//
//  Backs the create- and edit-recurring sheets. Same one-view-model
//  pattern as `TransactionFormViewModel` — a `Mode` enum decides
//  whether `save()` calls `create` or `update` on the recurring
//  repository, and edit mode pre-loads the form fields.
//
//  Pause is part of the form (toggle) so the user does not need a
//  separate "pause this template" gesture; flipping the toggle and
//  saving achieves the same thing and keeps the affordance discoverable.
//
//  After every successful save the view model schedules (or
//  cancels) the local reminder via `NotificationScheduler`. Engine
//  generation runs separately on app launch.
//

import Foundation
import OSLog

@MainActor
@Observable
final class RecurringFormViewModel {
    enum Mode {
        case create
        case edit(RecurringTransaction)
    }

    // MARK: - Form fields

    var name: String = ""
    var amountBuffer: String = ""
    var type: TransactionType = .expense {
        didSet {
            if oldValue != type { selectedCategoryID = nil }
        }
    }
    var frequency: RecurringFrequency = .monthly
    var nextDueDate: Date = Date()
    var selectedAccountID: UUID?
    var selectedCategoryID: UUID?
    var notifyDaysBefore: Int = 1
    var notes: String = ""
    var isPaused: Bool = false

    // MARK: - Loaded reference data

    private(set) var allCategories: [Category] = []
    private(set) var allAccounts: [Account] = []

    var categoriesForSelectedType: [Category] {
        let target: CategoryType = type == .income ? .income : .expense
        return allCategories.filter { $0.type == target }
    }

    var accounts: [Account] { allAccounts }
    var amount: Decimal { AmountBuffer.decimal(from: amountBuffer) }

    /// Save is enabled when the template has the minimum viable
    /// shape: a name, a positive amount, an account, and (for
    /// non-transfer types) a category. Transfers are not supported
    /// as recurring templates in Fase 6 — the UI hides the option.
    var canSave: Bool {
        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return false }
        guard amount > 0 else { return false }
        guard selectedAccountID != nil else { return false }
        return selectedCategoryID != nil
    }

    private(set) var isSaving: Bool = false
    private(set) var loadError: Error?

    let mode: Mode
    private let repositories: LanaRepositories
    private let scheduler: NotificationScheduler
    private let logger = Logger(subsystem: "sergio.Lana", category: "recurringForm")

    init(
        mode: Mode = .create,
        repositories: LanaRepositories,
        scheduler: NotificationScheduler = NotificationScheduler()
    ) {
        self.mode = mode
        self.repositories = repositories
        self.scheduler = scheduler

        if case let .edit(template) = mode {
            self.name = template.name
            self.amountBuffer = AmountBuffer.buffer(from: template.amount)
            self.type = template.type
            self.frequency = template.frequency
            self.nextDueDate = template.nextDueDate
            self.selectedAccountID = template.account?.id
            self.selectedCategoryID = template.category?.id
            self.notifyDaysBefore = template.notifyDaysBefore
            self.notes = template.notes
            self.isPaused = template.isPaused
        }
    }

    // MARK: - Loading

    func load() async {
        do {
            allCategories = try await repositories.category.fetchAll()
            allAccounts = try await repositories.account.fetchActive()
            if case .create = mode, selectedAccountID == nil {
                selectedAccountID = allAccounts.first?.id
            }
        } catch {
            loadError = error
            logger.error("Failed to load form references: \(String(reflecting: error), privacy: .public)")
        }
    }

    // MARK: - Save / delete

    @discardableResult
    func save() async -> Bool {
        guard canSave, !isSaving else { return false }
        isSaving = true
        defer { isSaving = false }

        let category = allCategories.first { $0.id == selectedCategoryID }
        let account = allAccounts.first { $0.id == selectedAccountID }
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)

        do {
            switch mode {
            case .create:
                let template = RecurringTransaction(
                    name: trimmedName,
                    amount: amount,
                    type: type,
                    frequency: frequency,
                    startDate: nextDueDate,
                    nextDueDate: nextDueDate,
                    isPaused: isPaused,
                    notifyDaysBefore: notifyDaysBefore,
                    notes: notes,
                    account: account,
                    category: category
                )
                try await repositories.recurring.create(template)
                await scheduler.schedule(for: template)
            case let .edit(template):
                template.name = trimmedName
                template.amount = amount
                template.type = type
                template.frequency = frequency
                template.nextDueDate = nextDueDate
                template.notifyDaysBefore = notifyDaysBefore
                template.notes = notes
                template.account = account
                template.category = category
                template.isPaused = isPaused
                try await repositories.recurring.update(template)
                await scheduler.schedule(for: template)
            }
            return true
        } catch {
            logger.error("Failed to save template: \(String(reflecting: error), privacy: .public)")
            return false
        }
    }

    @discardableResult
    func delete() async -> Bool {
        guard case let .edit(template) = mode else { return false }
        do {
            scheduler.cancel(templateID: template.id)
            try await repositories.recurring.delete(template)
            return true
        } catch {
            logger.error("Failed to delete template: \(String(reflecting: error), privacy: .public)")
            return false
        }
    }
}
