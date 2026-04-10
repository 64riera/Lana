//
//  AccountDetailViewModel.swift
//  Lana
//
//  Loads a single account's balance, credit-card metrics, and
//  transaction history. Delegates all math to `AccountCalculator`.
//

import Foundation
import OSLog

@MainActor
@Observable
final class AccountDetailViewModel {
    private(set) var balance: Decimal = 0
    private(set) var transactions: [Transaction] = []
    private(set) var isLoading: Bool = false
    private(set) var loadError: Error?

    // Credit card computed properties
    private(set) var creditUtilization: Double = 0
    private(set) var availableCredit: Decimal = 0
    private(set) var nextCutoffDate: Date?
    private(set) var nextPaymentDate: Date?

    let account: Account
    private let repositories: LanaRepositories
    private let calendar: Calendar
    private let logger = Logger(subsystem: "sergio.Lana", category: "accountDetail")

    init(
        account: Account,
        repositories: LanaRepositories,
        calendar: Calendar = .current
    ) {
        self.account = account
        self.repositories = repositories
        self.calendar = calendar
    }

    func reload() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let allTransactions = try await repositories.transaction.fetchAll()

            balance = AccountCalculator.balance(
                for: account,
                allTransactions: allTransactions
            )
            transactions = AccountCalculator.transactions(
                for: account,
                allTransactions: allTransactions
            )

            if account.type == .credit {
                creditUtilization = AccountCalculator.creditUtilization(
                    balance: balance,
                    creditLimit: account.creditLimit
                )
                availableCredit = AccountCalculator.availableCredit(
                    balance: balance,
                    creditLimit: account.creditLimit
                )
                let now = Date()
                nextCutoffDate = AccountCalculator.nextDate(
                    dayOfMonth: account.statementCutoffDay,
                    after: now,
                    calendar: calendar
                )
                nextPaymentDate = AccountCalculator.nextDate(
                    dayOfMonth: account.paymentDueDay,
                    after: now,
                    calendar: calendar
                )
            }
            loadError = nil
        } catch {
            loadError = error
            logger.error("Account detail reload failed: \(String(reflecting: error), privacy: .public)")
        }
    }

    /// Groups transactions by day for sectioned display.
    var groupedByDay: [(date: Date, transactions: [Transaction])] {
        let calendar = self.calendar
        let grouped = Dictionary(grouping: transactions) {
            calendar.startOfDay(for: $0.date)
        }
        return grouped.keys.sorted(by: >).map { day in
            (date: day, transactions: grouped[day]!)
        }
    }
}
