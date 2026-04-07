//
//  RecurringListViewModel.swift
//  Lana
//
//  Loads recurring templates from the repository and computes the
//  monthly summary shown in the header. Splits the loaded list into
//  active and paused so the UI can section them.
//

import Foundation
import OSLog

@MainActor
@Observable
final class RecurringListViewModel {
    private(set) var active: [RecurringTransaction] = []
    private(set) var paused: [RecurringTransaction] = []
    private(set) var monthlyExpenseEquivalent: Decimal = 0
    private(set) var monthlyIncomeEquivalent: Decimal = 0
    private(set) var isLoading: Bool = false
    private(set) var loadError: Error?

    private let repositories: LanaRepositories
    private let logger = Logger(subsystem: "sergio.Lana", category: "recurringList")

    init(repositories: LanaRepositories) {
        self.repositories = repositories
    }

    func reload() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let all = try await repositories.recurring.fetchAll()
            active = all.filter { !$0.isPaused }
            paused = all.filter { $0.isPaused }
            monthlyExpenseEquivalent = Self.monthlyEquivalent(active.filter { $0.type == .expense })
            monthlyIncomeEquivalent = Self.monthlyEquivalent(active.filter { $0.type == .income })
            loadError = nil
        } catch {
            loadError = error
            logger.error("Failed to load templates: \(String(reflecting: error), privacy: .public)")
        }
    }

    func delete(_ template: RecurringTransaction) async {
        do {
            try await repositories.recurring.delete(template)
            await reload()
        } catch {
            logger.error("Failed to delete template: \(String(reflecting: error), privacy: .public)")
        }
    }

    // MARK: - Pure helpers

    /// Sums the templates' amounts normalized to a per-month figure.
    /// `daily` × 30, `weekly` × 4.33, `biweekly` × 2.17, `monthly` × 1,
    /// `yearly` ÷ 12. Approximations are fine because this is a
    /// "what does my baseline look like" indicator, not a payroll
    /// computation.
    static func monthlyEquivalent(_ templates: [RecurringTransaction]) -> Decimal {
        templates.reduce(Decimal(0)) { partial, template in
            partial + monthlyFactor(template.frequency) * template.amount
        }
    }

    private static func monthlyFactor(_ frequency: RecurringFrequency) -> Decimal {
        switch frequency {
        case .daily: 30
        case .weekly: Decimal(string: "4.33") ?? 4
        case .biweekly: Decimal(string: "2.17") ?? 2
        case .monthly: 1
        case .yearly: Decimal(string: "0.0833") ?? 0
        }
    }
}
