//
//  RecurringTransaction.swift
//  Lana
//
//  A template that periodically generates `Transaction` records:
//  rent, salary, Netflix, gym membership.
//
//  The `RecurrenceEngine` (Fase 6) walks the list of active templates
//  whose `nextDueDate` has passed and materializes new `Transaction`
//  records, advancing `nextDueDate` according to `frequency`. Users
//  can pause a template (`isPaused == true`) to suspend generation
//  without losing the template definition.
//

import Foundation
import SwiftData

@Model
final class RecurringTransaction {
    var id: UUID = UUID()
    /// Display label, e.g. "Netflix subscription".
    var name: String = ""
    var amount: Decimal = 0
    var type: TransactionType = TransactionType.expense
    var frequency: RecurringFrequency = RecurringFrequency.monthly
    var startDate: Date = Date()
    var nextDueDate: Date = Date()
    var lastGeneratedDate: Date? = nil
    /// Optional sunset date. After this, the template stops
    /// generating new transactions even if not paused.
    var endDate: Date? = nil
    var isPaused: Bool = false
    /// How many days before the due date a reminder notification
    /// should fire. `0` disables reminders for this template.
    var notifyDaysBefore: Int = 1
    var notes: String = ""
    var createdAt: Date = Date()

    var account: Account?
    var category: Category?

    @Relationship(deleteRule: .nullify, inverse: \Transaction.generatedFrom)
    var generatedTransactions: [Transaction]?

    init(
        id: UUID = UUID(),
        name: String,
        amount: Decimal,
        type: TransactionType,
        frequency: RecurringFrequency,
        startDate: Date = Date(),
        nextDueDate: Date,
        endDate: Date? = nil,
        isPaused: Bool = false,
        notifyDaysBefore: Int = 1,
        notes: String = "",
        account: Account? = nil,
        category: Category? = nil,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.amount = amount
        self.type = type
        self.frequency = frequency
        self.startDate = startDate
        self.nextDueDate = nextDueDate
        self.endDate = endDate
        self.isPaused = isPaused
        self.notifyDaysBefore = notifyDaysBefore
        self.notes = notes
        self.account = account
        self.category = category
        self.createdAt = createdAt
    }
}
