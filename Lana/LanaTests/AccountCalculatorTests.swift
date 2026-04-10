//
//  AccountCalculatorTests.swift
//  LanaTests
//
//  Pure-function tests for account balance and credit card math.
//

import Foundation
import Testing
@testable import Lana

@MainActor
struct AccountCalculatorTests {
    private let calendar = Calendar(identifier: .gregorian)

    // MARK: - Balance

    @Test func balanceFromIncomeAndExpense() {
        let account = Account(name: "Checking", type: .debit, initialBalance: 1000)
        let transactions = [
            Transaction(amount: 500, type: .income, account: account),
            Transaction(amount: 200, type: .expense, account: account),
        ]
        let balance = AccountCalculator.balance(for: account, allTransactions: transactions)
        #expect(balance == 1300) // 1000 + 500 - 200
    }

    @Test func balanceIncludesTransfersInAndOut() {
        let checking = Account(name: "Checking", type: .debit, initialBalance: 1000)
        let savings = Account(name: "Savings", type: .savings, initialBalance: 500)
        // Transfer 300 from checking to savings
        let transfer = Transaction(
            amount: 300,
            type: .transfer,
            account: checking,
            transferDestination: savings
        )
        let checkingBalance = AccountCalculator.balance(
            for: checking, allTransactions: [transfer]
        )
        let savingsBalance = AccountCalculator.balance(
            for: savings, allTransactions: [transfer]
        )
        #expect(checkingBalance == 700)  // 1000 - 300
        #expect(savingsBalance == 800)   // 500 + 300
    }

    @Test func balanceIgnoresUnrelatedTransactions() {
        let account = Account(name: "Mine", type: .cash, initialBalance: 100)
        let other = Account(name: "Other", type: .debit)
        let tx = Transaction(amount: 50, type: .income, account: other)
        let balance = AccountCalculator.balance(for: account, allTransactions: [tx])
        #expect(balance == 100) // unrelated tx ignored
    }

    // MARK: - Transactions for account

    @Test func transactionsForAccountIncludesTransfersIn() {
        let checking = Account(name: "Checking", type: .debit)
        let savings = Account(name: "Savings", type: .savings)
        let expense = Transaction(amount: 50, type: .expense, account: checking)
        let transfer = Transaction(
            amount: 100, type: .transfer, account: savings, transferDestination: checking
        )
        let unrelated = Transaction(amount: 30, type: .income, account: savings)

        let result = AccountCalculator.transactions(
            for: checking, allTransactions: [expense, transfer, unrelated]
        )
        #expect(result.count == 2) // expense + incoming transfer
    }

    // MARK: - Credit card

    @Test func creditUtilizationComputes() {
        // Balance of -800 on a 1000 limit = 80% utilized
        let utilization = AccountCalculator.creditUtilization(balance: -800, creditLimit: 1000)
        #expect(utilization == 0.8)
    }

    @Test func creditUtilizationZeroWhenNoLimit() {
        let utilization = AccountCalculator.creditUtilization(balance: -500, creditLimit: 0)
        #expect(utilization == 0)
    }

    @Test func creditUtilizationZeroWhenPositiveBalance() {
        // Positive balance means overpaid — no utilization
        let utilization = AccountCalculator.creditUtilization(balance: 100, creditLimit: 1000)
        #expect(utilization == 0)
    }

    @Test func availableCreditComputes() {
        let available = AccountCalculator.availableCredit(balance: -300, creditLimit: 1000)
        #expect(available == 700)
    }

    // MARK: - Next date

    @Test func nextDateFutureInSameMonth() {
        // April 10, cutoff day 20 → April 20
        let now = date(2026, 4, 10)
        let result = AccountCalculator.nextDate(dayOfMonth: 20, after: now, calendar: calendar)
        #expect(result != nil)
        let comps = calendar.dateComponents([.month, .day], from: result!)
        #expect(comps.month == 4)
        #expect(comps.day == 20)
    }

    @Test func nextDateRollsToNextMonth() {
        // April 25, cutoff day 15 → May 15
        let now = date(2026, 4, 25)
        let result = AccountCalculator.nextDate(dayOfMonth: 15, after: now, calendar: calendar)
        #expect(result != nil)
        let comps = calendar.dateComponents([.month, .day], from: result!)
        #expect(comps.month == 5)
        #expect(comps.day == 15)
    }

    @Test func nextDateNilWhenZero() {
        let result = AccountCalculator.nextDate(dayOfMonth: 0, after: Date(), calendar: calendar)
        #expect(result == nil)
    }

    // MARK: - Default icons

    @Test func defaultIconsAreDifferentPerType() {
        let icons = AccountType.allCases.map { AccountCalculator.defaultIcon(for: $0) }
        let unique = Set(icons)
        #expect(unique.count == AccountType.allCases.count)
    }

    // MARK: - Helpers

    private func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        var c = DateComponents()
        c.year = year; c.month = month; c.day = day
        return calendar.date(from: c)!
    }
}
