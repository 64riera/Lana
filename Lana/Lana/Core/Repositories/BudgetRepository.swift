//
//  BudgetRepository.swift
//  Lana
//
//  Protocol + local SwiftData implementation for `Budget`.
//

import Foundation
import SwiftData

protocol BudgetRepository: Sendable {
    func create(_ budget: Budget) async throws
    func update(_ budget: Budget) async throws
    func delete(_ budget: Budget) async throws
    func fetchAll() async throws -> [Budget]
    func fetch(forCategory categoryID: UUID) async throws -> [Budget]
    func fetch(byID id: UUID) async throws -> Budget?
}

@MainActor
final class LocalBudgetRepository: BudgetRepository {
    private let context: ModelContext

    init(context: ModelContext) {
        self.context = context
    }

    func create(_ budget: Budget) async throws {
        context.insert(budget)
        try context.save()
    }

    func update(_ budget: Budget) async throws {
        try context.save()
    }

    func delete(_ budget: Budget) async throws {
        context.delete(budget)
        try context.save()
    }

    func fetchAll() async throws -> [Budget] {
        let descriptor = FetchDescriptor<Budget>(
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )
        return try context.fetch(descriptor)
    }

    func fetch(forCategory categoryID: UUID) async throws -> [Budget] {
        // In-memory filter to avoid #Predicate quirks with optional
        // relationships. Budget counts are bounded by category count
        // so the cost is negligible.
        let all = try await fetchAll()
        return all.filter { $0.category?.id == categoryID }
    }

    func fetch(byID id: UUID) async throws -> Budget? {
        let descriptor = FetchDescriptor<Budget>(
            predicate: #Predicate { $0.id == id }
        )
        return try context.fetch(descriptor).first
    }
}
