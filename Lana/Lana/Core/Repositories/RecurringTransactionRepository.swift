//
//  RecurringTransactionRepository.swift
//  Lana
//
//  Protocol + local SwiftData implementation for `RecurringTransaction`.
//
//  The recurrence engine (Fase 6) consumes `fetchActive()` to know
//  which templates to evaluate on each app launch.
//

import Foundation
import SwiftData

protocol RecurringTransactionRepository: Sendable {
    func create(_ template: RecurringTransaction) async throws
    func update(_ template: RecurringTransaction) async throws
    func delete(_ template: RecurringTransaction) async throws
    func fetchAll() async throws -> [RecurringTransaction]
    func fetchActive() async throws -> [RecurringTransaction]
    func fetch(byID id: UUID) async throws -> RecurringTransaction?
}

@MainActor
final class LocalRecurringTransactionRepository: RecurringTransactionRepository {
    private let context: ModelContext

    init(context: ModelContext) {
        self.context = context
    }

    func create(_ template: RecurringTransaction) async throws {
        context.insert(template)
        try context.save()
    }

    func update(_ template: RecurringTransaction) async throws {
        try context.save()
    }

    func delete(_ template: RecurringTransaction) async throws {
        context.delete(template)
        try context.save()
    }

    func fetchAll() async throws -> [RecurringTransaction] {
        let descriptor = FetchDescriptor<RecurringTransaction>(
            sortBy: [SortDescriptor(\.nextDueDate)]
        )
        return try context.fetch(descriptor)
    }

    func fetchActive() async throws -> [RecurringTransaction] {
        let descriptor = FetchDescriptor<RecurringTransaction>(
            predicate: #Predicate { $0.isPaused == false },
            sortBy: [SortDescriptor(\.nextDueDate)]
        )
        return try context.fetch(descriptor)
    }

    func fetch(byID id: UUID) async throws -> RecurringTransaction? {
        let descriptor = FetchDescriptor<RecurringTransaction>(
            predicate: #Predicate { $0.id == id }
        )
        return try context.fetch(descriptor).first
    }
}
