//
//  Category.swift
//  Lana
//
//  A classification tag for transactions: "Food", "Salary", "Rent",
//  etc. Categories are typed as either income or expense (see
//  `CategoryType`) so the new-transaction sheet only shows the
//  relevant ones.
//
//  System categories (`isSystem == true`) are seeded by the
//  `CategorySeeder` on first launch and cannot be deleted from the
//  UI — only renamed/recolored. User-created categories are fully
//  mutable.
//

import Foundation
import SwiftData

@Model
final class Category {
    var id: UUID = UUID()
    var name: String = ""
    var type: CategoryType = CategoryType.expense
    var iconSymbol: String = "tag.fill"
    var colorHex: String = "0x6B7280"
    /// Marks the seeded defaults so the UI can prevent destructive
    /// operations on them and the seeder can avoid duplicating them.
    var isSystem: Bool = false
    var displayOrder: Int = 0
    var createdAt: Date = Date()

    @Relationship(deleteRule: .nullify, inverse: \Transaction.category)
    var transactions: [Transaction]?

    @Relationship(deleteRule: .nullify, inverse: \Budget.category)
    var budgets: [Budget]?

    @Relationship(deleteRule: .nullify, inverse: \RecurringTransaction.category)
    var recurringTransactions: [RecurringTransaction]?

    init(
        id: UUID = UUID(),
        name: String,
        type: CategoryType,
        iconSymbol: String = "tag.fill",
        colorHex: String = "0x6B7280",
        isSystem: Bool = false,
        displayOrder: Int = 0,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.type = type
        self.iconSymbol = iconSymbol
        self.colorHex = colorHex
        self.isSystem = isSystem
        self.displayOrder = displayOrder
        self.createdAt = createdAt
    }
}
