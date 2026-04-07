//
//  RecurrenceEngine.swift
//  Lana
//
//  Materializes pending `Transaction` records from active
//  `RecurringTransaction` templates. Pure logic — no SwiftData,
//  no SwiftUI, no system calendars beyond the one passed in. The
//  runner that persists the engine's output lives in
//  `RecurrenceEngineRunner`; this file is intentionally easy to
//  unit-test in isolation.
//
//  Algorithm:
//   For every active template whose `nextDueDate <= now`, generate
//   one new `Transaction` per past-due date and advance
//   `nextDueDate` to the next future occurrence according to
//   `frequency`. Stops if `endDate` is set and the next date would
//   cross it.
//
//  Why generate every past period instead of just one:
//   If the user opens the app after a 3-week vacation, monthly
//   templates should still produce a single new transaction (the
//   one that came due during the vacation), but daily templates
//   should produce 21 transactions. Materializing every past
//   occurrence keeps the user's history honest without manual
//   intervention.
//

import Foundation

enum RecurrenceEngine {
    /// What changed after a single engine pass. The runner persists
    /// these via the repository layer.
    struct Result {
        /// Templates whose `nextDueDate` (and `lastGeneratedDate`)
        /// were advanced and need to be saved back to storage.
        let updatedTemplates: [RecurringTransaction]
        /// Brand-new transaction records to insert.
        let newTransactions: [Transaction]
    }

    /// Walks `templates` and returns the work the runner needs to
    /// commit. Templates passed in are mutated in place
    /// (`@Model` reference semantics): `nextDueDate` is advanced and
    /// `lastGeneratedDate` is set whenever generation happens.
    static func materialize(
        templates: [RecurringTransaction],
        now: Date,
        calendar: Calendar
    ) -> Result {
        var updatedTemplates: [RecurringTransaction] = []
        var newTransactions: [Transaction] = []

        for template in templates where !template.isPaused {
            let originalNext = template.nextDueDate
            var dueDate = template.nextDueDate
            var didGenerate = false

            // Walk every past-due occurrence. Stops when the cursor
            // is in the future or has crossed the optional end date.
            while dueDate <= now {
                if let endDate = template.endDate, dueDate > endDate { break }

                let transaction = Transaction(
                    amount: template.amount,
                    date: dueDate,
                    type: template.type,
                    notes: template.notes,
                    account: template.account,
                    category: template.type == .transfer ? nil : template.category,
                    generatedFrom: template
                )
                newTransactions.append(transaction)
                template.lastGeneratedDate = dueDate
                didGenerate = true

                guard let next = nextDate(
                    after: dueDate,
                    frequency: template.frequency,
                    calendar: calendar
                ) else { break }
                dueDate = next
            }

            if didGenerate {
                template.nextDueDate = dueDate
                updatedTemplates.append(template)
            } else if dueDate != originalNext {
                // No transactions generated but cursor moved
                // (shouldn't happen with the current algorithm,
                // but defensive: capture the change anyway).
                template.nextDueDate = dueDate
                updatedTemplates.append(template)
            }
        }

        return Result(
            updatedTemplates: updatedTemplates,
            newTransactions: newTransactions
        )
    }

    /// Calendar arithmetic for advancing one period. Returned as
    /// optional because `Calendar.date(byAdding:)` can theoretically
    /// fail; in practice it returns a value for any reasonable input.
    static func nextDate(
        after date: Date,
        frequency: RecurringFrequency,
        calendar: Calendar
    ) -> Date? {
        switch frequency {
        case .daily:
            return calendar.date(byAdding: .day, value: 1, to: date)
        case .weekly:
            return calendar.date(byAdding: .weekOfYear, value: 1, to: date)
        case .biweekly:
            return calendar.date(byAdding: .weekOfYear, value: 2, to: date)
        case .monthly:
            return calendar.date(byAdding: .month, value: 1, to: date)
        case .yearly:
            return calendar.date(byAdding: .year, value: 1, to: date)
        }
    }
}
