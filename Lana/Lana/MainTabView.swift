//
//  MainTabView.swift
//  Lana
//
//  Tab container shown after onboarding completes. Holds the core
//  feature tabs. Settings lives in the Dashboard toolbar (gear icon)
//  to keep the tab bar focused on the four main workflows.
//

import SwiftUI

struct MainTabView: View {
    @Environment(\.repositories) private var repositories

    let lockManager: AppLockManager

    var body: some View {
        TabView {
            Tab("Overview", systemImage: "chart.pie.fill") {
                DashboardView(lockManager: lockManager)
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
        }
        .tint(Color.lanaAccent)
        // On every app activation: materialize past-due recurring
        // transactions, then evaluate budgets so any threshold
        // crossings post their notification right away.
        .task {
            guard let repositories else { return }
            await RecurrenceEngineRunner(repositories: repositories).run()
            await BudgetAlertService(repositories: repositories).evaluate()
            await WidgetDataService.refresh(repositories: repositories)
        }
    }
}
