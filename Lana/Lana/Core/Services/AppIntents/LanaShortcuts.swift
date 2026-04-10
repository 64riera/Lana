//
//  LanaShortcuts.swift
//  Lana
//
//  Registers Lana's App Intents as Siri Shortcuts with suggested
//  invocation phrases. The system surfaces these in Spotlight,
//  Shortcuts app, and Siri suggestions.
//

import AppIntents

struct LanaShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: AddExpenseIntent(),
            phrases: [
                "Add expense in \(.applicationName)",
                "Record expense in \(.applicationName)",
                "New expense in \(.applicationName)",
            ],
            shortTitle: "Add Expense",
            systemImageName: "plus.circle.fill"
        )
    }
}
