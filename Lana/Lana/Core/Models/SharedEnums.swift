//
//  SharedEnums.swift
//  Lana
//
//  Enum types shared across multiple SwiftData @Model classes. They
//  live in one file to keep cross-cutting domain vocabulary in one
//  place and to avoid each model file declaring its own.
//
//  Conventions:
//   - String raw values: human-readable in CloudKit and persistence
//     dumps, stable across reorderings, easy to debug.
//   - Sendable: required by Swift 6 strict concurrency for any value
//     stored in @MainActor models or passed across actor boundaries.
//   - Codable + CaseIterable: needed for SwiftData persistence and
//     for SwiftUI pickers respectively.
//

import Foundation

// MARK: - Transactions

/// Direction of money movement.
///
/// `transfer` is a flow between two of the user's own accounts and
/// must not be counted as either income or expense in totals.
enum TransactionType: String, Codable, Sendable, CaseIterable, Identifiable {
    case income
    case expense
    case transfer

    var id: String { rawValue }
}

// MARK: - Accounts

/// What kind of pocket holds the money.
enum AccountType: String, Codable, Sendable, CaseIterable, Identifiable {
    case cash
    case debit
    case credit
    case savings
    case investment

    var id: String { rawValue }
}

// MARK: - Categories

/// Whether a category is meant to classify incomes or expenses.
///
/// Categories are typed so that the new-transaction sheet can show
/// only the relevant ones depending on whether the user is recording
/// money in or money out. A handful of categories may be relevant to
/// both directions ("Refund", for example) — for those we duplicate
/// the entry, one per direction, to keep the model simple.
enum CategoryType: String, Codable, Sendable, CaseIterable, Identifiable {
    case income
    case expense

    var id: String { rawValue }
}

// MARK: - Recurrence

/// How often a `RecurringTransaction` template generates new
/// transactions.
enum RecurringFrequency: String, Codable, Sendable, CaseIterable, Identifiable {
    case daily
    case weekly
    case biweekly
    case monthly
    case yearly

    var id: String { rawValue }
}

// MARK: - Budgets

/// The window of time a budget covers.
enum BudgetPeriod: String, Codable, Sendable, CaseIterable, Identifiable {
    case weekly
    case monthly

    var id: String { rawValue }
}

// MARK: - Goals

/// Lifecycle state of a savings goal.
enum GoalStatus: String, Codable, Sendable, CaseIterable, Identifiable {
    case active
    case completed
    case abandoned

    var id: String { rawValue }
}

// MARK: - Debts

/// Repayment strategy hint for the debts module.
///
/// `snowball` pays smallest balances first for psychological wins.
/// `avalanche` pays highest interest rates first for mathematical
/// optimality. The user picks one per debt or globally; the field is
/// just a hint, the actual schedule is computed elsewhere.
enum DebtStrategy: String, Codable, Sendable, CaseIterable, Identifiable {
    case snowball
    case avalanche

    var id: String { rawValue }
}
