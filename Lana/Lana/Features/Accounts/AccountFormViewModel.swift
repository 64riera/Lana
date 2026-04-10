//
//  AccountFormViewModel.swift
//  Lana
//
//  Backs the create- and edit-account sheet. Validates name + type,
//  exposes credit-card fields conditionally, and persists via the
//  account repository.
//

import Foundation
import OSLog

@MainActor
@Observable
final class AccountFormViewModel {
    enum Mode {
        case create
        case edit(Account)
    }

    // MARK: - Form fields

    var name: String = ""
    var type: AccountType = .cash {
        didSet {
            if type != .credit {
                creditLimitBuffer = ""
                statementCutoffDay = 0
                paymentDueDay = 0
            }
            iconSymbol = AccountCalculator.defaultIcon(for: type)
            colorHex = AccountCalculator.defaultColor(for: type)
        }
    }
    var currencyCode: String = "MXN"
    var initialBalanceBuffer: String = ""
    var iconSymbol: String = "banknote.fill"
    var colorHex: String = "0x16A34A"
    var includeInTotals: Bool = true

    // Credit card fields
    var creditLimitBuffer: String = ""
    var statementCutoffDay: Int = 0
    var paymentDueDay: Int = 0

    var isCreditCard: Bool { type == .credit }

    var initialBalance: Decimal { AmountBuffer.decimal(from: initialBalanceBuffer) }
    var creditLimit: Decimal { AmountBuffer.decimal(from: creditLimitBuffer) }

    var canSave: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private(set) var isSaving: Bool = false
    private(set) var loadError: Error?

    let mode: Mode
    private let repositories: LanaRepositories
    private let logger = Logger(subsystem: "sergio.Lana", category: "accountForm")

    init(mode: Mode = .create, repositories: LanaRepositories) {
        self.mode = mode
        self.repositories = repositories

        if case let .edit(account) = mode {
            self.name = account.name
            self.type = account.type
            self.currencyCode = account.currencyCode
            self.initialBalanceBuffer = AmountBuffer.buffer(from: account.initialBalance)
            self.iconSymbol = account.iconSymbol
            self.colorHex = account.colorHex
            self.includeInTotals = account.includeInTotals
            self.creditLimitBuffer = AmountBuffer.buffer(from: account.creditLimit)
            self.statementCutoffDay = account.statementCutoffDay
            self.paymentDueDay = account.paymentDueDay
        }
    }

    // MARK: - Save / delete / archive

    @discardableResult
    func save() async -> Bool {
        guard canSave, !isSaving else { return false }
        isSaving = true
        defer { isSaving = false }

        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)

        do {
            switch mode {
            case .create:
                let account = Account(
                    name: trimmedName,
                    type: type,
                    currencyCode: currencyCode,
                    initialBalance: initialBalance,
                    iconSymbol: iconSymbol,
                    colorHex: colorHex,
                    includeInTotals: includeInTotals,
                    creditLimit: isCreditCard ? creditLimit : 0,
                    statementCutoffDay: isCreditCard ? statementCutoffDay : 0,
                    paymentDueDay: isCreditCard ? paymentDueDay : 0
                )
                try await repositories.account.create(account)
            case let .edit(account):
                account.name = trimmedName
                account.type = type
                account.currencyCode = currencyCode
                account.initialBalance = initialBalance
                account.iconSymbol = iconSymbol
                account.colorHex = colorHex
                account.includeInTotals = includeInTotals
                account.creditLimit = isCreditCard ? creditLimit : 0
                account.statementCutoffDay = isCreditCard ? statementCutoffDay : 0
                account.paymentDueDay = isCreditCard ? paymentDueDay : 0
                try await repositories.account.update(account)
            }
            return true
        } catch {
            logger.error("Failed to save account: \(String(reflecting: error), privacy: .public)")
            return false
        }
    }

    /// Soft-deletes (archives) so historical transactions are preserved.
    @discardableResult
    func archive() async -> Bool {
        guard case let .edit(account) = mode else { return false }
        do {
            account.isArchived = true
            try await repositories.account.update(account)
            return true
        } catch {
            logger.error("Failed to archive account: \(String(reflecting: error), privacy: .public)")
            return false
        }
    }

    /// Hard delete — permanently removes the account and its transactions.
    @discardableResult
    func delete() async -> Bool {
        guard case let .edit(account) = mode else { return false }
        do {
            try await repositories.account.delete(account)
            return true
        } catch {
            logger.error("Failed to delete account: \(String(reflecting: error), privacy: .public)")
            return false
        }
    }
}
