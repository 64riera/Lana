//
//  AccountCalculator.swift
//  Lana
//
//  Pure functions for computing account balances and credit card
//  metrics. No side effects, no SwiftData — easy to test.
//

import Foundation

enum AccountCalculator {
    /// Computed balance for a single account considering all related
    /// transactions: income adds, expense subtracts, outgoing transfers
    /// subtract, incoming transfers add.
    static func balance(
        for account: Account,
        allTransactions: [Transaction]
    ) -> Decimal {
        var result = account.initialBalance
        for tx in allTransactions {
            let isSource = tx.account?.id == account.id
            let isDestination = tx.transferDestination?.id == account.id
            switch tx.type {
            case .income where isSource:
                result += tx.amount
            case .expense where isSource:
                result -= tx.amount
            case .transfer where isSource:
                result -= tx.amount
            case .transfer where isDestination:
                result += tx.amount
            default:
                break
            }
        }
        return result
    }

    /// All transactions related to a given account: those where the
    /// account is the source OR the transfer destination. Sorted by
    /// date descending (most recent first).
    static func transactions(
        for account: Account,
        allTransactions: [Transaction]
    ) -> [Transaction] {
        allTransactions
            .filter { tx in
                tx.account?.id == account.id
                    || tx.transferDestination?.id == account.id
            }
            .sorted { $0.date > $1.date }
    }

    // MARK: - Credit card helpers

    /// How much of the credit limit is currently used. Returns 0 when
    /// the limit is zero or the balance is positive (no debt).
    static func creditUtilization(balance: Decimal, creditLimit: Decimal) -> Double {
        guard creditLimit > 0 else { return 0 }
        // For credit cards, a negative balance = debt owed.
        // Utilization = |debt| / limit.
        let debt = max(-balance, 0)
        return NSDecimalNumber(decimal: debt / creditLimit).doubleValue
    }

    /// Available credit remaining on a card.
    static func availableCredit(balance: Decimal, creditLimit: Decimal) -> Decimal {
        guard creditLimit > 0 else { return 0 }
        // balance is typically negative for cards (debt), so
        // available = limit - |debt| = limit + balance.
        return creditLimit + balance
    }

    /// Next occurrence of a given day-of-month from `now`.
    /// Returns nil if `dayOfMonth` is 0 (unset).
    static func nextDate(
        dayOfMonth: Int,
        after now: Date,
        calendar: Calendar
    ) -> Date? {
        guard dayOfMonth > 0 else { return nil }
        let comps = calendar.dateComponents([.year, .month, .day], from: now)
        let currentDay = comps.day ?? 1
        var target = DateComponents()
        target.year = comps.year
        target.day = min(dayOfMonth, 28)
        if currentDay < dayOfMonth {
            target.month = comps.month
        } else {
            target.month = (comps.month ?? 1) + 1
        }
        return calendar.date(from: target)
    }

    // MARK: - Default icon per account type

    static func defaultIcon(for type: AccountType) -> String {
        switch type {
        case .cash: "banknote.fill"
        case .debit: "creditcard.fill"
        case .credit: "creditcard.trianglebadge.exclamationmark.fill"
        case .savings: "building.columns.fill"
        case .investment: "chart.line.uptrend.xyaxis"
        }
    }

    /// Sensible default color hex per account type.
    static func defaultColor(for type: AccountType) -> String {
        switch type {
        case .cash: "0x16A34A"
        case .debit: "0x2563EB"
        case .credit: "0xDC2626"
        case .savings: "0x059669"
        case .investment: "0x7C3AED"
        }
    }
}
