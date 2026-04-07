//
//  Budget.swift
//  Lana
//
//  A spending limit assigned to a `Category` for a recurring period
//  (weekly or monthly). The "spent so far" figure is computed at
//  query time by summing transactions in the period — it is NOT
//  stored on the budget itself, since it would constantly drift out
//  of sync with edits to underlying transactions.
//

import Foundation
import SwiftData

@Model
final class Budget {
    var id: UUID = UUID()
    var amount: Decimal = 0
    var period: BudgetPeriod = BudgetPeriod.monthly
    /// Anchor date for period rollovers. For monthly budgets the
    /// budget always covers the calendar month containing this
    /// anchor; the anchor is mostly used for the initial setup.
    var startDate: Date = Date()
    /// Whether the user wants to be notified at each threshold.
    var alertAt75: Bool = true
    var alertAt90: Bool = true
    var alertAt100: Bool = true
    var notes: String = ""
    var createdAt: Date = Date()

    var category: Category?

    init(
        id: UUID = UUID(),
        amount: Decimal,
        period: BudgetPeriod = .monthly,
        startDate: Date = Date(),
        alertAt75: Bool = true,
        alertAt90: Bool = true,
        alertAt100: Bool = true,
        notes: String = "",
        category: Category? = nil,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.amount = amount
        self.period = period
        self.startDate = startDate
        self.alertAt75 = alertAt75
        self.alertAt90 = alertAt90
        self.alertAt100 = alertAt100
        self.notes = notes
        self.category = category
        self.createdAt = createdAt
    }
}
