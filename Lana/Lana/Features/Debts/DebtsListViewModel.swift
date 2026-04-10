//
//  DebtsListViewModel.swift
//  Lana
//
//  Loads all debts, computes progress for each, and splits them into
//  active vs paid-off. Provides a strategy-ordered view and an
//  aggregate summary card.
//

import Foundation
import OSLog

@MainActor
@Observable
final class DebtsListViewModel {
    struct Row: Identifiable {
        let debt: Debt
        let progress: DebtCalculator.Progress
        var id: UUID { debt.id }
    }

    private(set) var activeRows: [Row] = []
    private(set) var paidOffRows: [Row] = []
    private(set) var summary: DebtCalculator.DebtSummary?
    private(set) var isLoading: Bool = false
    private(set) var loadError: Error?

    /// Which strategy ordering to show in the "priority" section.
    var displayStrategy: DebtStrategy = .snowball

    private let repositories: LanaRepositories
    private let logger = Logger(subsystem: "sergio.Lana", category: "debtsList")

    init(repositories: LanaRepositories) {
        self.repositories = repositories
    }

    func reload() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let debts = try await repositories.debt.fetchAll()
            let active = debts.filter { $0.paidOffAt == nil }
            let paidOff = debts.filter { $0.paidOffAt != nil }

            activeRows = ordered(active).map { debt in
                Row(debt: debt, progress: DebtCalculator.progress(for: debt))
            }
            paidOffRows = paidOff.map { debt in
                Row(debt: debt, progress: DebtCalculator.progress(for: debt))
            }
            summary = DebtCalculator.summary(for: active)
            loadError = nil
        } catch {
            loadError = error
            logger.error("Failed to load debts: \(String(reflecting: error), privacy: .public)")
        }
    }

    func delete(_ debt: Debt) async {
        do {
            try await repositories.debt.delete(debt)
            await reload()
        } catch {
            logger.error("Failed to delete debt: \(String(reflecting: error), privacy: .public)")
        }
    }

    private func ordered(_ debts: [Debt]) -> [Debt] {
        switch displayStrategy {
        case .snowball: DebtCalculator.snowballOrder(debts)
        case .avalanche: DebtCalculator.avalancheOrder(debts)
        }
    }
}
