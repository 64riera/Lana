//
//  Account.swift
//  Lana
//
//  An "account" is any pocket the user holds money in: cash, checking,
//  savings, credit card, brokerage. The aggregate of all non-archived
//  accounts (with `includeInTotals == true`) defines the user's net
//  worth at a given moment.
//
//  Schema notes:
//   - Every property has a default value: required by CloudKit-backed
//     SwiftData containers (Fase 15 will switch the container on; the
//     schema must be CloudKit-compatible from day 1 to avoid a hard
//     migration).
//   - The to-many `transactions` relationship is optional (`[Transaction]?`)
//     for the same reason — CloudKit cannot represent a required
//     to-many.
//   - Cascading deletes use `.nullify`: CloudKit does not support
//     `.cascade`. The `LocalAccountRepository` handles cascading
//     manually for the cases where it actually matters.
//

import Foundation
import SwiftData

@Model
final class Account {
    var id: UUID = UUID()
    var name: String = ""
    var type: AccountType = AccountType.cash
    var currencyCode: String = "MXN"
    var initialBalance: Decimal = 0
    var iconSymbol: String = "wallet.pass.fill"
    var colorHex: String = "0x00B383"
    var isArchived: Bool = false
    /// If `false`, this account is excluded from net worth and
    /// dashboard totals (useful for tracking-only external accounts).
    var includeInTotals: Bool = true
    var displayOrder: Int = 0
    var createdAt: Date = Date()

    // MARK: - Credit card fields (only meaningful when type == .credit)

    /// Maximum credit line. Zero means "not a credit card" or "no limit set".
    var creditLimit: Decimal = 0
    /// Day of month the statement closes (1–28). Zero means unset.
    var statementCutoffDay: Int = 0
    /// Day of month payment is due (1–28). Zero means unset.
    var paymentDueDay: Int = 0

    @Relationship(deleteRule: .nullify, inverse: \Transaction.account)
    var transactions: [Transaction]?

    /// Transfers that land IN this account. The source of the
    /// transfer is the other side of each transaction's `account`.
    @Relationship(deleteRule: .nullify, inverse: \Transaction.transferDestination)
    var incomingTransfers: [Transaction]?

    @Relationship(deleteRule: .nullify, inverse: \RecurringTransaction.account)
    var recurringTransactions: [RecurringTransaction]?

    @Relationship(deleteRule: .nullify, inverse: \Goal.linkedAccount)
    var goals: [Goal]?

    @Relationship(deleteRule: .nullify, inverse: \Debt.linkedAccount)
    var debts: [Debt]?

    init(
        id: UUID = UUID(),
        name: String,
        type: AccountType,
        currencyCode: String = "MXN",
        initialBalance: Decimal = 0,
        iconSymbol: String = "wallet.pass.fill",
        colorHex: String = "0x00B383",
        isArchived: Bool = false,
        includeInTotals: Bool = true,
        displayOrder: Int = 0,
        createdAt: Date = Date(),
        creditLimit: Decimal = 0,
        statementCutoffDay: Int = 0,
        paymentDueDay: Int = 0
    ) {
        self.id = id
        self.name = name
        self.type = type
        self.currencyCode = currencyCode
        self.initialBalance = initialBalance
        self.iconSymbol = iconSymbol
        self.colorHex = colorHex
        self.isArchived = isArchived
        self.includeInTotals = includeInTotals
        self.displayOrder = displayOrder
        self.createdAt = createdAt
        self.creditLimit = creditLimit
        self.statementCutoffDay = statementCutoffDay
        self.paymentDueDay = paymentDueDay
    }
}
