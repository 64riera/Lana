//
//  AccountRepository.swift
//  Lana
//
//  Protocol + local SwiftData implementation for `Account`.
//
//  Repository pattern: every feature consumes the protocol, never
//  SwiftData directly. This is what enables the Free → Premium
//  swap from `LocalAccountRepository` to a future
//  `CloudAccountRepository` without rewriting any feature code.
//
//  All methods are `async throws`. Today the local implementation
//  resolves them synchronously inside the @MainActor isolation; in
//  Fase 15 the CloudKit implementation will use the same signatures
//  with real `await` points. Keeping the API async from day 1 means
//  no breaking refactor when CloudKit lands.
//
//  Cascade behavior:
//  Deleting an account also deletes its transactions. This is a
//  conscious business rule — historical preservation is what
//  archiving (`isArchived`) is for. The cascade is implemented
//  manually here because CloudKit-backed SwiftData does not support
//  `.cascade` delete rules.
//

import Foundation
import SwiftData

protocol AccountRepository: Sendable {
    func create(_ account: Account) async throws
    func update(_ account: Account) async throws
    func delete(_ account: Account) async throws
    func fetchAll() async throws -> [Account]
    func fetchActive() async throws -> [Account]
    func fetch(byID id: UUID) async throws -> Account?
}

@MainActor
final class LocalAccountRepository: AccountRepository {
    private let context: ModelContext

    init(context: ModelContext) {
        self.context = context
    }

    func create(_ account: Account) async throws {
        context.insert(account)
        try context.save()
    }

    func update(_ account: Account) async throws {
        try context.save()
    }

    func delete(_ account: Account) async throws {
        // Manual cascade: SwiftData + CloudKit cannot represent
        // `.cascade`, so we wipe transactions tied to this account
        // explicitly before removing the account itself.
        if let transactions = account.transactions {
            for transaction in transactions {
                context.delete(transaction)
            }
        }
        context.delete(account)
        try context.save()
    }

    func fetchAll() async throws -> [Account] {
        let descriptor = FetchDescriptor<Account>(
            sortBy: [
                SortDescriptor(\.displayOrder),
                SortDescriptor(\.createdAt),
            ]
        )
        return try context.fetch(descriptor)
    }

    func fetchActive() async throws -> [Account] {
        let descriptor = FetchDescriptor<Account>(
            predicate: #Predicate { $0.isArchived == false },
            sortBy: [
                SortDescriptor(\.displayOrder),
                SortDescriptor(\.createdAt),
            ]
        )
        return try context.fetch(descriptor)
    }

    func fetch(byID id: UUID) async throws -> Account? {
        let descriptor = FetchDescriptor<Account>(
            predicate: #Predicate { $0.id == id }
        )
        return try context.fetch(descriptor).first
    }
}
