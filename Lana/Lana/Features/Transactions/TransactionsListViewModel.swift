//
//  TransactionsListViewModel.swift
//  Lana
//
//  Loads transactions from the repository, groups them by calendar
//  day, and exposes per-day totals for the section headers.
//
//  Grouping happens in memory after the fetch. The repository returns
//  transactions sorted by date descending, so the resulting groups are
//  also in newest-first order.
//

import Foundation
import OSLog

@MainActor
@Observable
final class TransactionsListViewModel {
    /// One day's worth of transactions plus its income/expense totals.
    /// Identified by the day's `Date` so SwiftUI can diff `ForEach`
    /// updates correctly.
    struct DayGroup: Identifiable {
        let day: Date
        let transactions: [Transaction]
        let incomeTotal: Decimal
        let expenseTotal: Decimal

        var id: Date { day }
    }

    private(set) var groups: [DayGroup] = []
    private(set) var isLoading: Bool = false
    private(set) var loadError: Error?

    private let repositories: LanaRepositories
    private let logger = Logger(subsystem: "sergio.Lana", category: "transactionsList")

    init(repositories: LanaRepositories) {
        self.repositories = repositories
    }

    /// Fetches every transaction and rebuilds the day groups. Call
    /// from the view's `.task` and after any mutation that bubbles
    /// back from a child sheet.
    func reload() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let transactions = try await repositories.transaction.fetchAll()
            groups = Self.groupByDay(transactions)
            loadError = nil
        } catch {
            loadError = error
            logger.error("Failed to load transactions: \(String(reflecting: error), privacy: .public)")
        }
    }

    func delete(_ transaction: Transaction) async {
        do {
            try await repositories.transaction.delete(transaction)
            await reload()
        } catch {
            logger.error("Failed to delete transaction: \(String(reflecting: error), privacy: .public)")
        }
    }

    // MARK: - Pure grouping (testable)

    /// Buckets transactions by `Calendar.current.startOfDay(for:)`,
    /// preserving the input's relative order. Income/expense totals
    /// are computed per group; transfers are excluded from both
    /// (they cancel out across the user's net worth).
    static func groupByDay(_ transactions: [Transaction]) -> [DayGroup] {
        let calendar = Calendar.current
        var orderedDays: [Date] = []
        var bucket: [Date: [Transaction]] = [:]

        for transaction in transactions {
            let day = calendar.startOfDay(for: transaction.date)
            if bucket[day] == nil {
                bucket[day] = []
                orderedDays.append(day)
            }
            bucket[day]?.append(transaction)
        }

        return orderedDays.map { day in
            let items = bucket[day] ?? []
            let income = items
                .filter { $0.type == .income }
                .reduce(Decimal(0)) { $0 + $1.amount }
            let expense = items
                .filter { $0.type == .expense }
                .reduce(Decimal(0)) { $0 + $1.amount }
            return DayGroup(
                day: day,
                transactions: items,
                incomeTotal: income,
                expenseTotal: expense
            )
        }
    }
}
