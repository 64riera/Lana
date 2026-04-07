//
//  Seeder.swift
//  Lana
//
//  Idempotent first-launch data seeder. Inserts the default category
//  set and a default cash account if those records don't exist yet.
//
//  Idempotency is critical: the seeder is called on every launch,
//  not just the first one. It detects pre-existing seed records (via
//  `Category.isSystem` and "any account exists" respectively) and
//  skips when they're already present. Users can rename or delete
//  seeded entries afterwards without the seeder re-creating them.
//
//  Localization note (TODO Fase 17): seed names are stored in English
//  for now. When proper localized seeding lands, we'll route them
//  through `String(localized:)` so first launch picks the user's
//  locale. For now this is a known limitation — users can rename via
//  the UI when categories management ships in Fase 5+.
//

import Foundation
import SwiftData

@MainActor
struct LanaSeeder {
    let context: ModelContext

    /// Runs every seeder section. Safe to call repeatedly.
    func seedIfNeeded() throws {
        try seedCategoriesIfNeeded()
        try seedDefaultAccountIfNeeded()
    }

    // MARK: - Categories

    private func seedCategoriesIfNeeded() throws {
        let descriptor = FetchDescriptor<Category>(
            predicate: #Predicate { $0.isSystem }
        )
        let existingSystemCategories = try context.fetch(descriptor)
        guard existingSystemCategories.isEmpty else { return }

        for (index, seed) in Self.defaultCategories.enumerated() {
            let category = Category(
                name: seed.name,
                type: seed.type,
                iconSymbol: seed.icon,
                colorHex: seed.color,
                isSystem: true,
                displayOrder: index
            )
            context.insert(category)
        }
        try context.save()
    }

    // MARK: - Default account

    private func seedDefaultAccountIfNeeded() throws {
        let descriptor = FetchDescriptor<Account>()
        let existingAccounts = try context.fetch(descriptor)
        guard existingAccounts.isEmpty else { return }

        let cash = Account(
            name: "Cash",
            type: .cash,
            currencyCode: Locale.current.currency?.identifier ?? "USD",
            initialBalance: 0,
            iconSymbol: "banknote.fill",
            colorHex: "0x00B383"
        )
        context.insert(cash)
        try context.save()
    }

    // MARK: - Default category seed list

    private struct CategorySeed {
        let name: String
        let type: CategoryType
        let icon: String
        let color: String
    }

    private static let defaultCategories: [CategorySeed] = [
        // Expense
        CategorySeed(name: "Food", type: .expense, icon: "fork.knife", color: "0xF59E0B"),
        CategorySeed(name: "Transport", type: .expense, icon: "car.fill", color: "0x6366F1"),
        CategorySeed(name: "Housing", type: .expense, icon: "house.fill", color: "0x8B5CF6"),
        CategorySeed(name: "Shopping", type: .expense, icon: "cart.fill", color: "0xEC4899"),
        CategorySeed(name: "Entertainment", type: .expense, icon: "gamecontroller.fill", color: "0xA855F7"),
        CategorySeed(name: "Health", type: .expense, icon: "heart.fill", color: "0xEF4444"),
        CategorySeed(name: "Bills", type: .expense, icon: "doc.text.fill", color: "0x14B8A6"),
        CategorySeed(name: "Subscriptions", type: .expense, icon: "repeat.circle.fill", color: "0x06B6D4"),
        CategorySeed(name: "Other expense", type: .expense, icon: "ellipsis.circle.fill", color: "0x6B7280"),
        // Income
        CategorySeed(name: "Salary", type: .income, icon: "banknote.fill", color: "0x22C55E"),
        CategorySeed(name: "Freelance", type: .income, icon: "briefcase.fill", color: "0x10B981"),
        CategorySeed(name: "Investment", type: .income, icon: "chart.line.uptrend.xyaxis", color: "0x059669"),
        CategorySeed(name: "Gift", type: .income, icon: "gift.fill", color: "0x84CC16"),
        CategorySeed(name: "Other income", type: .income, icon: "plus.circle.fill", color: "0x65A30D"),
    ]
}
