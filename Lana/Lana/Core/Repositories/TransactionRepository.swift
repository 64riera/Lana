//
//  TransactionRepository.swift
//  Lana
//
//  Protocol + local SwiftData implementation for `Transaction`.
//
//  This is the highest-traffic repository: most features end up
//  reading transactions one way or another (dashboard totals, lists,
//  reports, budget computations). Predicates are used wherever
//  practical so SwiftData filters at the storage layer instead of
//  loading everything into memory.
//

import Foundation
import SwiftData

protocol TransactionRepository: Sendable {
    func create(_ transaction: Transaction) async throws
    func update(_ transaction: Transaction) async throws
    func delete(_ transaction: Transaction) async throws
    func fetchAll() async throws -> [Transaction]
    func fetch(byID id: UUID) async throws -> Transaction?
    func fetch(in range: ClosedRange<Date>) async throws -> [Transaction]
    func fetch(forAccount accountID: UUID) async throws -> [Transaction]
}

@MainActor
final class LocalTransactionRepository: TransactionRepository {
    private let context: ModelContext

    init(context: ModelContext) {
        self.context = context
    }

    func create(_ transaction: Transaction) async throws {
        // `updatedAt` is also bumped on creation so the field is
        // never nil and always represents "the last time this row
        // was touched".
        transaction.updatedAt = Date()
        context.insert(transaction)
        try context.save()
    }

    func update(_ transaction: Transaction) async throws {
        transaction.updatedAt = Date()
        try context.save()
    }

    func delete(_ transaction: Transaction) async throws {
        context.delete(transaction)
        try context.save()
    }

    func fetchAll() async throws -> [Transaction] {
        let descriptor = FetchDescriptor<Transaction>(
            sortBy: [SortDescriptor(\.date, order: .reverse)]
        )
        return try context.fetch(descriptor)
    }

    func fetch(byID id: UUID) async throws -> Transaction? {
        let descriptor = FetchDescriptor<Transaction>(
            predicate: #Predicate { $0.id == id }
        )
        return try context.fetch(descriptor).first
    }

    func fetch(in range: ClosedRange<Date>) async throws -> [Transaction] {
        let lowerBound = range.lowerBound
        let upperBound = range.upperBound
        let descriptor = FetchDescriptor<Transaction>(
            predicate: #Predicate {
                $0.date >= lowerBound && $0.date <= upperBound
            },
            sortBy: [SortDescriptor(\.date, order: .reverse)]
        )
        return try context.fetch(descriptor)
    }

    func fetch(forAccount accountID: UUID) async throws -> [Transaction] {
        // Optional-relationship comparisons in #Predicate are
        // historically buggy, so we filter in memory after pulling
        // by date order. Per-account transaction sets are bounded
        // by user activity (typically thousands at most), so the
        // cost is acceptable here.
        let all = try await fetchAll()
        return all.filter { $0.account?.id == accountID }
    }
}
