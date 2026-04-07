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
    var body: some View {
        TabView {
            Tab("Overview", systemImage: "chart.pie.fill") {
                DashboardView()
            }
            Tab("Transactions", systemImage: "list.bullet.rectangle.portrait.fill") {
                TransactionsListView()
            }
        }
        .tint(Color.lanaAccent)
    }
}

#Preview {
    MainTabView()
}
