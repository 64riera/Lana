//
//  GoalRepository.swift
//  Lana
//
//  Protocol + local SwiftData implementation for `Goal`.
//

import Foundation
import SwiftData

protocol GoalRepository: Sendable {
    func create(_ goal: Goal) async throws
    func update(_ goal: Goal) async throws
    func delete(_ goal: Goal) async throws
    func fetchAll() async throws -> [Goal]
    func fetchActive() async throws -> [Goal]
    func fetch(byID id: UUID) async throws -> Goal?
}

@MainActor
final class LocalGoalRepository: GoalRepository {
    private let context: ModelContext

    init(context: ModelContext) {
        self.context = context
    }

    func create(_ goal: Goal) async throws {
        context.insert(goal)
        try context.save()
    }

    func update(_ goal: Goal) async throws {
        try context.save()
    }

    func delete(_ goal: Goal) async throws {
        context.delete(goal)
        try context.save()
    }

    func fetchAll() async throws -> [Goal] {
        let descriptor = FetchDescriptor<Goal>(
            sortBy: [
                SortDescriptor(\.createdAt, order: .reverse),
            ]
        )
        return try context.fetch(descriptor)
    }

    func fetchActive() async throws -> [Goal] {
        // In-memory filter — enum equality in #Predicate is unreliable.
        let all = try await fetchAll()
        return all.filter { $0.status == .active }
    }

    func fetch(byID id: UUID) async throws -> Goal? {
        let descriptor = FetchDescriptor<Goal>(
            predicate: #Predicate { $0.id == id }
        )
        return try context.fetch(descriptor).first
    }
}
