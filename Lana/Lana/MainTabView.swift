//
//  MainTabView.swift
//  Lana
//
//  Tab container shown after onboarding completes. Holds the
//  dashboard (home) and the transactions list. Future phases will
//  add Budgets, Goals and Settings tabs alongside these two.
//
//  Why a TabView and not a sidebar / nav stack:
//   - Lana's primary screens are siblings, not children. The
//     dashboard summarizes; the list captures and edits. They are
//     equally entry-able and the tab bar is the iOS-idiomatic way
//     to express that.
//   - The plan-doc explicitly favors a flat navigation tree over a
//     deep one for personal-finance use cases ("3-second story").
//

import SwiftUI

struct MainTabView: View {
    @Environment(\.repositories) private var repositories

    var body: some View {
        TabView {
            Tab("Overview", systemImage: "chart.pie.fill") {
                DashboardView()
            }
            Tab("Transactions", systemImage: "list.bullet.rectangle.portrait.fill") {
                TransactionsListView()
            }
            Tab("Budgets", systemImage: "chart.bar.fill") {
                BudgetsListView()
            }
            Tab("Goals", systemImage: "target") {
                GoalsListView()
            }
            Tab("Recurring", systemImage: "repeat") {
                RecurringListView()
            }
        }
        .tint(Color.lanaAccent)
        // On every app activation: materialize past-due recurring
        // transactions, then evaluate budgets so any threshold
        // crossings (driven either by the new transactions or by
        // catch-up imports) post their notification right away.
        // Both passes are idempotent fire-and-forget — they never
        // block UI and do nothing when nothing is due.
        .task {
            guard let repositories else { return }
            await RecurrenceEngineRunner(repositories: repositories).run()
            await BudgetAlertService(repositories: repositories).evaluate()
        }
    }
}

#Preview {
    MainTabView()
}
