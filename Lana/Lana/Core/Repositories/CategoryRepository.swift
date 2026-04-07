//
//  CategoryRepository.swift
//  Lana
//
//  Protocol + local SwiftData implementation for `Category`.
//
//  Deleting a category nullifies its transactions' `category`
//  reference (handled by SwiftData's `.nullify` rule). The
//  transactions remain — they simply become "uncategorized" until
//  reassigned by the user. This matches user expectation: deleting a
//  classification should not erase historical records.
//

import Foundation
import SwiftData

protocol CategoryRepository: Sendable {
    func create(_ category: Category) async throws
    func update(_ category: Category) async throws
    func delete(_ category: Category) async throws
    func fetchAll() async throws -> [Category]
    func fetch(byType type: CategoryType) async throws -> [Category]
    func fetch(byID id: UUID) async throws -> Category?
}

@MainActor
final class LocalCategoryRepository: CategoryRepository {
    private let context: ModelContext

    init(context: ModelContext) {
        self.context = context
    }

    func create(_ category: Category) async throws {
        context.insert(category)
        try context.save()
    }

    func update(_ category: Category) async throws {
        try context.save()
    }

    func delete(_ category: Category) async throws {
        context.delete(category)
        try context.save()
    }

    func fetchAll() async throws -> [Category] {
        let descriptor = FetchDescriptor<Category>(
            sortBy: [
                SortDescriptor(\.displayOrder),
                SortDescriptor(\.name),
            ]
        )
        return try context.fetch(descriptor)
    }

    func fetch(byType type: CategoryType) async throws -> [Category] {
        // SwiftData #Predicate has known instability with
        // RawRepresentable enum equality, so we filter in memory.
        // The category set is small (dozens at most), so this is
        // cheap and reliable.
        let all = try await fetchAll()
        return all.filter { $0.type == type }
    }

    func fetch(byID id: UUID) async throws -> Category? {
        let descriptor = FetchDescriptor<Category>(
            predicate: #Predicate { $0.id == id }
        )
        return try context.fetch(descriptor).first
    }
}
