//
//  AddExpenseIntent.swift
//  Lana
//
//  App Intent for adding an expense via Siri and Spotlight.
//  "Hey Siri, add expense in Lana" opens the app. A future phase
//  may accept amount/category parameters for hands-free entry.
//

import AppIntents

struct AddExpenseIntent: AppIntent {
    static let title: LocalizedStringResource = "Add expense"
    static let description: IntentDescription = "Open Lana to record a new expense."

    /// Opens the main app when the intent runs. The user then taps
    /// the floating action button or uses the pre-presented form.
    static let openAppWhenRun: Bool = true

    func perform() async throws -> some IntentResult {
        .result()
    }
}
