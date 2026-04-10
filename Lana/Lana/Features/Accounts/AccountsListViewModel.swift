//
//  AccountsListViewModel.swift
//  Lana
//
//  Loads all active accounts and computes each one's current balance
//  using `AccountCalculator`. Groups accounts by type for display.
//

import Foundation
import OSLog

@MainActor
@Observable
final class AccountsListViewModel {
    struct Row: Identifiable {
        let account: Account
        let balance: Decimal
        var id: UUID { account.id }
    }

    private(set) var rows: [Row] = []
    private(set) var netWorth: Decimal = 0
    private(set) var displayCurrencyCode: String = "USD"
    private(set) var isLoading: Bool = false
    private(set) var loadError: Error?

    private let repositories: LanaRepositories
    private let logger = Logger(subsystem: "sergio.Lana", category: "accountsList")

    init(repositories: LanaRepositories) {
        self.repositories = repositories
    }

    func reload() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let accounts = try await repositories.account.fetchActive()
            let allTransactions = try await repositories.transaction.fetchAll()

            rows = accounts.map { account in
                Row(
                    account: account,
                    balance: AccountCalculator.balance(
                        for: account,
                        allTransactions: allTransactions
                    )
                )
            }

            netWorth = rows
                .filter { $0.account.includeInTotals }
                .reduce(Decimal(0)) { $0 + $1.balance }

            displayCurrencyCode = accounts.first?.currencyCode ?? displayCurrencyCode
            loadError = nil
        } catch {
            loadError = error
            logger.error("Failed to load accounts: \(String(reflecting: error), privacy: .public)")
        }
    }

    /// Groups for sectioned display: only types that have at least one account.
    var groupedRows: [(type: AccountType, rows: [Row])] {
        let grouped = Dictionary(grouping: rows) { $0.account.type }
        return AccountType.allCases.compactMap { type in
            guard let typeRows = grouped[type], !typeRows.isEmpty else { return nil }
            return (type: type, rows: typeRows)
        }
    }

    func delete(_ account: Account) async {
        do {
            try await repositories.account.delete(account)
            await reload()
        } catch {
            logger.error("Failed to delete account: \(String(reflecting: error), privacy: .public)")
        }
    }
}
