//
//  LanaWidgetBundle.swift
//  LanaWidgets
//
//  Entry point for the Lana widget extension. Registers every widget
//  family (home screen small/medium/large, lock screen, control center).
//

import SwiftUI
import WidgetKit

@main
struct LanaWidgetBundle: WidgetBundle {
    var body: some Widget {
        MonthBalanceWidget()
        TodayExpenseWidget()
        DashboardWidget()
        LockScreenBalanceWidget()
        AddExpenseControl()
    }
}
