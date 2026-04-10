//
//  GoalsListViewModel.swift
//  Lana
//
//  Loads goals and computes progress snapshots for each one.
//  Splits active vs inactive (completed + abandoned) for the UI.
//

import Foundation
import OSLog

@MainActor
@Observable
final class GoalsListViewModel {
    struct Row: Identifiable {
        let goal: Goal
        let progress: GoalCalculator.Progress
        var id: UUID { goal.id }
    }

    private(set) var activeRows: [Row] = []
    private(set) var inactiveRows: [Row] = []
    private(set) var isLoading: Bool = false
    private(set) var loadError: Error?

    private let repositories: LanaRepositories
    private let logger = Logger(subsystem: "sergio.Lana", category: "goalsList")

    init(repositories: LanaRepositories) {
        self.repositories = repositories
    }

    func reload() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let goals = try await repositories.goal.fetchAll()
            let now = Date()
            let calendar = Calendar.current
            let rows = goals.map { goal in
                Row(
                    goal: goal,
                    progress: GoalCalculator.progress(
                        for: goal,
                        now: now,
                        calendar: calendar
                    )
                )
            }
            activeRows = rows.filter { $0.goal.status == .active }
            inactiveRows = rows.filter { $0.goal.status != .active }
            loadError = nil
        } catch {
            loadError = error
            logger.error("Failed to load goals: \(String(reflecting: error), privacy: .public)")
        }
    }

    func delete(_ goal: Goal) async {
        do {
            try await repositories.goal.delete(goal)
            await reload()
        } catch {
            logger.error("Failed to delete goal: \(String(reflecting: error), privacy: .public)")
        }
    }
}
