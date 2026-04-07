//
//  DebtRepository.swift
//  Lana
//
//  Protocol + local SwiftData implementation for `Debt`.
//

import Foundation
import SwiftData

protocol DebtRepository: Sendable {
    func create(_ debt: Debt) async throws
    func update(_ debt: Debt) async throws
    func delete(_ debt: Debt) async throws
    func fetchAll() async throws -> [Debt]
    func fetchActive() async throws -> [Debt]
    func fetch(byID id: UUID) async throws -> Debt?
}

@MainActor
final class LocalDebtRepository: DebtRepository {
    private let context: ModelContext

    init(context: ModelContext) {
        self.context = context
    }

    func create(_ debt: Debt) async throws {
        context.insert(debt)
        try context.save()
    }

    func update(_ debt: Debt) async throws {
        try context.save()
    }

    func delete(_ debt: Debt) async throws {
        context.delete(debt)
        try context.save()
    }

    func fetchAll() async throws -> [Debt] {
        let descriptor = FetchDescriptor<Debt>(
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )
        return try context.fetch(descriptor)
    }

    func fetchActive() async throws -> [Debt] {
        let descriptor = FetchDescriptor<Debt>(
            predicate: #Predicate { $0.paidOffAt == nil },
            sortBy: [SortDescriptor(\.dueDayOfMonth)]
        )
        return try context.fetch(descriptor)
    }

    func fetch(byID id: UUID) async throws -> Debt? {
        let descriptor = FetchDescriptor<Debt>(
            predicate: #Predicate { $0.id == id }
        )
        return try context.fetch(descriptor).first
    }
}
