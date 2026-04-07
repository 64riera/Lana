//
//  RecurrenceEngineRunner.swift
//  Lana
//
//  Persists the work that `RecurrenceEngine.materialize` produces.
//  Kept separate from the engine so the engine itself stays pure
//  and easy to test, while this file owns all the repository
//  side-effects.
//
//  Where it runs: invoked from `MainTabView.task` on every app
//  launch and tab activation. Calling it more often than necessary
//  is harmless — it's a no-op when no template is past due.
//

import Foundation
import OSLog

@MainActor
struct RecurrenceEngineRunner {
    let repositories: LanaRepositories
    private let logger = Logger(subsystem: "sergio.Lana", category: "recurrence")

    init(repositories: LanaRepositories) {
        self.repositories = repositories
    }

    /// Runs the engine, persists generated transactions, and saves
    /// the advanced templates back. Returns the number of new
    /// transactions created so callers can decide whether to refresh
    /// dependent UI (dashboard, transactions list).
    @discardableResult
    func run(now: Date = Date()) async -> Int {
        do {
            let templates = try await repositories.recurring.fetchActive()
            let result = RecurrenceEngine.materialize(
                templates: templates,
                now: now,
                calendar: .current
            )

            for transaction in result.newTransactions {
                try await repositories.transaction.create(transaction)
            }
            for template in result.updatedTemplates {
                try await repositories.recurring.update(template)
            }

            if !result.newTransactions.isEmpty {
                logger.info(
                    "Recurrence engine generated \(result.newTransactions.count, privacy: .public) transactions"
                )
            }
            return result.newTransactions.count
        } catch {
            logger.error("Recurrence engine failed: \(String(reflecting: error), privacy: .public)")
            return 0
        }
    }
}
