//
//  MainTabView.swift
//  Lana
//
//  Tab container shown after onboarding completes. Holds the core
//  feature tabs plus settings. Settings is at the end — convention
//  in finance apps is to keep the most-used features leftmost.
//

import SwiftUI

struct MainTabView: View {
    @Environment(\.repositories) private var repositories

    let lockManager: AppLockManager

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
            Tab("Settings", systemImage: "gearshape.fill") {
                NavigationStack {
                    SettingsView(lockManager: lockManager)
                }
            }
        }
        .tint(Color.lanaAccent)
        // On every app activation: materialize past-due recurring
        // transactions, then evaluate budgets so any threshold
        // crossings post their notification right away.
        .task {
            guard let repositories else { return }
            await RecurrenceEngineRunner(repositories: repositories).run()
            await BudgetAlertService(repositories: repositories).evaluate()
        }
    }
}
