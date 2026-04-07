//
//  BudgetsListViewModel.swift
//  Lana
//
//  Loads budgets and current-period transactions, then computes a
//  `BudgetCalculator.Progress` for each one. The view consumes the
//  rows by zipping budgets to their progress snapshots.
//

import Foundation
import OSLog

@MainActor
@Observable
final class BudgetsListViewModel {
    /// One row in the list: the persistent budget plus its
    /// computed progress for the current period.
    struct Row: Identifiable {
        let budget: Budget
        let progress: BudgetCalculator.Progress
        var id: UUID { budget.id }
    }

    private(set) var rows: [Row] = []
    private(set) var isLoading: Bool = false
    private(set) var loadError: Error?

    private let repositories: LanaRepositories
    private let calendar: Calendar
    private let logger = Logger(subsystem: "sergio.Lana", category: "budgetsList")

    init(repositories: LanaRepositories, calendar: Calendar = .current) {
        self.repositories = repositories
        self.calendar = calendar
    }

    func reload() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let budgets = try await repositories.budget.fetchAll()
            let transactions = try await repositories.transaction.fetchAll()
            let now = Date()
            rows = budgets.map { budget in
                Row(
                    budget: budget,
                    progress: BudgetCalculator.progress(
                        for: budget,
                        in: transactions,
                        now: now,
                        calendar: calendar
                    )
                )
            }
            // Sort by remaining headroom — most-at-risk first.
            rows.sort { lhs, rhs in
                lhs.progress.fraction > rhs.progress.fraction
            }
            loadError = nil
        } catch {
            loadError = error
            logger.error("Failed to load budgets: \(String(reflecting: error), privacy: .public)")
        }
    }

    func delete(_ budget: Budget) async {
        do {
            try await repositories.budget.delete(budget)
            await reload()
        } catch {
            logger.error("Failed to delete budget: \(String(reflecting: error), privacy: .public)")
        }
    }
}
