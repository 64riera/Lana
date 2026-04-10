//
//  DebtFormViewModel.swift
//  Lana
//
//  Backs the create/edit debt sheet. Includes a "make payment" action
//  that reduces the current balance and auto-marks the debt as paid
//  off when the balance reaches zero.
//

import Foundation
import OSLog

@MainActor
@Observable
final class DebtFormViewModel {
    enum Mode {
        case create
        case edit(Debt)
    }

    // MARK: - Form fields

    var name: String = ""
    var principalBuffer: String = ""
    var currentBalanceBuffer: String = ""
    var annualRateBuffer: String = ""
    var minimumPaymentBuffer: String = ""
    var dueDayOfMonth: Int = 1
    var strategy: DebtStrategy = .snowball
    var selectedAccountID: UUID?
    var notes: String = ""

    // Payment flow (edit mode)
    var paymentBuffer: String = ""
    var paymentAmount: Decimal { AmountBuffer.decimal(from: paymentBuffer) }

    // MARK: - Reference data

    private(set) var allAccounts: [Account] = []

    var principal: Decimal { AmountBuffer.decimal(from: principalBuffer) }
    var currentBalance: Decimal { AmountBuffer.decimal(from: currentBalanceBuffer) }
    var annualRate: Decimal {
        // User types "18" meaning 18%, store as 0.18
        AmountBuffer.decimal(from: annualRateBuffer) / 100
    }
    var minimumPayment: Decimal { AmountBuffer.decimal(from: minimumPaymentBuffer) }

    var canSave: Bool {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return !trimmedName.isEmpty && principal > 0 && currentBalance >= 0
    }

    private(set) var isSaving: Bool = false
    private(set) var loadError: Error?

    let mode: Mode
    private let repositories: LanaRepositories
    private let logger = Logger(subsystem: "sergio.Lana", category: "debtForm")

    init(mode: Mode = .create, repositories: LanaRepositories) {
        self.mode = mode
        self.repositories = repositories

        if case let .edit(debt) = mode {
            self.name = debt.name
            self.principalBuffer = AmountBuffer.buffer(from: debt.principal)
            self.currentBalanceBuffer = AmountBuffer.buffer(from: debt.currentBalance)
            // Display rate as percentage (e.g. 18 for 0.18)
            self.annualRateBuffer = AmountBuffer.buffer(from: debt.annualInterestRate * 100)
            self.minimumPaymentBuffer = AmountBuffer.buffer(from: debt.minimumPayment)
            self.dueDayOfMonth = debt.dueDayOfMonth
            self.strategy = debt.strategy
            self.selectedAccountID = debt.linkedAccount?.id
            self.notes = debt.notes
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

    // MARK: - Save / delete / pay

    @discardableResult
    func save() async -> Bool {
        guard canSave, !isSaving else { return false }
        isSaving = true
        defer { isSaving = false }

        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let linkedAccount = allAccounts.first { $0.id == selectedAccountID }

        do {
            switch mode {
            case .create:
                let debt = Debt(
                    name: trimmedName,
                    principal: principal,
                    currentBalance: currentBalance,
                    annualInterestRate: annualRate,
                    minimumPayment: minimumPayment,
                    dueDayOfMonth: dueDayOfMonth,
                    strategy: strategy,
                    notes: notes,
                    linkedAccount: linkedAccount
                )
                try await repositories.debt.create(debt)
            case let .edit(debt):
                debt.name = trimmedName
                debt.principal = principal
                debt.currentBalance = currentBalance
                debt.annualInterestRate = annualRate
                debt.minimumPayment = minimumPayment
                debt.dueDayOfMonth = dueDayOfMonth
                debt.strategy = strategy
                debt.notes = notes
                debt.linkedAccount = linkedAccount
                try await repositories.debt.update(debt)
            }
            return true
        } catch {
            logger.error("Failed to save debt: \(String(reflecting: error), privacy: .public)")
            return false
        }
    }

    /// Reduces the debt's balance. Auto-marks as paid off at zero.
    @discardableResult
    func makePayment() async -> Bool {
        guard case let .edit(debt) = mode, paymentAmount > 0 else { return false }
        isSaving = true
        defer { isSaving = false }
        do {
            debt.currentBalance = max(debt.currentBalance - paymentAmount, 0)
            if debt.currentBalance == 0 {
                debt.paidOffAt = Date()
            }
            try await repositories.debt.update(debt)
            // Update form state to reflect the new balance.
            currentBalanceBuffer = AmountBuffer.buffer(from: debt.currentBalance)
            paymentBuffer = ""
            return true
        } catch {
            logger.error("Failed to record payment: \(String(reflecting: error), privacy: .public)")
            return false
        }
    }

    @discardableResult
    func delete() async -> Bool {
        guard case let .edit(debt) = mode else { return false }
        do {
            try await repositories.debt.delete(debt)
            return true
        } catch {
            logger.error("Failed to delete debt: \(String(reflecting: error), privacy: .public)")
            return false
        }
    }
}
