//
//  GoalFormViewModel.swift
//  Lana
//
//  Backs the create- and edit-goal sheets plus the "add funds"
//  contribution flow. The contribution action bumps
//  `goal.currentAmount` and optionally marks the goal as complete
//  when the target is reached.
//

import Foundation
import OSLog

@MainActor
@Observable
final class GoalFormViewModel {
    enum Mode {
        case create
        case edit(Goal)
    }

    // MARK: - Form fields

    var name: String = ""
    var targetAmountBuffer: String = ""
    var deadline: Date? = nil
    var hasDeadline: Bool = false
    var iconSymbol: String = "target"
    var colorHex: String = "0x00B383"
    var selectedAccountID: UUID?
    var notes: String = ""

    // MARK: - Contribution (edit mode only)

    /// Buffer for the quick-add contribution sheet.
    var contributionBuffer: String = ""
    var contributionAmount: Decimal { AmountBuffer.decimal(from: contributionBuffer) }

    // MARK: - Reference data

    private(set) var allAccounts: [Account] = []
    var targetAmount: Decimal { AmountBuffer.decimal(from: targetAmountBuffer) }

    var canSave: Bool {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return !trimmedName.isEmpty && targetAmount > 0
    }

    private(set) var isSaving: Bool = false
    private(set) var loadError: Error?

    let mode: Mode
    private let repositories: LanaRepositories
    private let logger = Logger(subsystem: "sergio.Lana", category: "goalForm")

    init(mode: Mode = .create, repositories: LanaRepositories) {
        self.mode = mode
        self.repositories = repositories

        if case let .edit(goal) = mode {
            self.name = goal.name
            self.targetAmountBuffer = AmountBuffer.buffer(from: goal.targetAmount)
            self.deadline = goal.deadline
            self.hasDeadline = goal.deadline != nil
            self.iconSymbol = goal.iconSymbol
            self.colorHex = goal.colorHex
            self.selectedAccountID = goal.linkedAccount?.id
            self.notes = goal.notes
        }
    }

    func load() async {
        do {
            allAccounts = try await repositories.account.fetchActive()
        } catch {
            loadError = error
            logger.error("Failed to load accounts: \(String(reflecting: error), privacy: .public)")
        }
    }

    // MARK: - Save / delete / contribute

    @discardableResult
    func save() async -> Bool {
        guard canSave, !isSaving else { return false }
        isSaving = true
        defer { isSaving = false }

        let linkedAccount = allAccounts.first { $0.id == selectedAccountID }
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let effectiveDeadline = hasDeadline ? deadline : nil

        do {
            switch mode {
            case .create:
                let goal = Goal(
                    name: trimmedName,
                    targetAmount: targetAmount,
                    deadline: effectiveDeadline,
                    iconSymbol: iconSymbol,
                    colorHex: colorHex,
                    notes: notes,
                    linkedAccount: linkedAccount
                )
                try await repositories.goal.create(goal)
            case let .edit(goal):
                goal.name = trimmedName
                goal.targetAmount = targetAmount
                goal.deadline = effectiveDeadline
                goal.iconSymbol = iconSymbol
                goal.colorHex = colorHex
                goal.notes = notes
                goal.linkedAccount = linkedAccount
                try await repositories.goal.update(goal)
            }
            return true
        } catch {
            logger.error("Failed to save goal: \(String(reflecting: error), privacy: .public)")
            return false
        }
    }

    /// Adds `contributionAmount` to the goal's current total. Auto-
    /// marks the goal as completed when the target is reached.
    @discardableResult
    func contribute() async -> Bool {
        guard case let .edit(goal) = mode, contributionAmount > 0 else { return false }
        isSaving = true
        defer { isSaving = false }
        do {
            goal.currentAmount += contributionAmount
            if goal.currentAmount >= goal.targetAmount && goal.status == .active {
                goal.status = .completed
                goal.completedAt = Date()
            }
            try await repositories.goal.update(goal)
            contributionBuffer = ""
            return true
        } catch {
            logger.error("Failed to contribute: \(String(reflecting: error), privacy: .public)")
            return false
        }
    }

    /// Marks the goal as abandoned without deleting it.
    @discardableResult
    func abandon() async -> Bool {
        guard case let .edit(goal) = mode else { return false }
        do {
            goal.status = .abandoned
            try await repositories.goal.update(goal)
            return true
        } catch {
            logger.error("Failed to abandon goal: \(String(reflecting: error), privacy: .public)")
            return false
        }
    }

    @discardableResult
    func delete() async -> Bool {
        guard case let .edit(goal) = mode else { return false }
        do {
            try await repositories.goal.delete(goal)
            return true
        } catch {
            logger.error("Failed to delete goal: \(String(reflecting: error), privacy: .public)")
            return false
        }
    }
}
