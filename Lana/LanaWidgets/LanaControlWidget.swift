//
//  LanaControlWidget.swift
//  LanaWidgets
//
//  Control Center button that opens Lana. Tapping it launches the
//  app so the user can quickly add an expense.
//

import AppIntents
import SwiftUI
import WidgetKit

struct AddExpenseControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "sergio.Lana.AddExpenseControl") {
            ControlWidgetButton(action: OpenLanaIntent()) {
                Label("Add Expense", systemImage: "plus.circle.fill")
            }
        }
        .displayName("Lana")
        .description("Open Lana to add an expense.")
    }
}

/// Lightweight intent that simply opens the main app. Defined in
/// the widget extension because it only needs to trigger an app
/// launch — no data mutation.
struct OpenLanaIntent: AppIntent {
    static let title: LocalizedStringResource = "Open Lana"
    static let openAppWhenRun: Bool = true

    func perform() async throws -> some IntentResult {
        .result()
    }
}
