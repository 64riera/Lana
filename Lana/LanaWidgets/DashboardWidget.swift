//
//  DashboardWidget.swift
//  LanaWidgets
//
//  Large widget: mini dashboard with balance, month income/expense/net,
//  a 7-day expense bar chart, and top categories. The full financial
//  picture without opening the app.
//

import Charts
import SwiftUI
import WidgetKit

struct DashboardWidget: Widget {
    let kind = "sergio.Lana.Dashboard"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: DashboardProvider()) { entry in
            DashboardWidgetView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("Dashboard")
        .description("Balance, monthly summary, and spending trend.")
        .supportedFamilies([.systemLarge])
    }
}

// MARK: - Timeline

struct DashboardEntry: TimelineEntry {
    let date: Date
    let balance: Decimal
    let monthIncome: Decimal
    let monthExpense: Decimal
    let monthNet: Decimal
    let monthName: String
    let last7Days: [WidgetSnapshot.DayExpense]
    let topCategories: [WidgetSnapshot.CategoryEntry]
    let currencyCode: String
    let isPlaceholder: Bool
}

struct DashboardProvider: TimelineProvider {
    func placeholder(in context: Context) -> DashboardEntry {
        entry(from: .placeholder, isPlaceholder: true)
    }

    func getSnapshot(in context: Context, completion: @escaping (DashboardEntry) -> Void) {
        let data = WidgetSnapshot.read() ?? .placeholder
        completion(entry(from: data, isPlaceholder: context.isPreview))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<DashboardEntry>) -> Void) {
        let data = WidgetSnapshot.read() ?? .placeholder
        let entry = entry(from: data, isPlaceholder: false)
        let nextUpdate = Calendar.current.date(byAdding: .minute, value: 30, to: Date()) ?? Date()
        completion(Timeline(entries: [entry], policy: .after(nextUpdate)))
    }

    private func entry(from data: WidgetSnapshot, isPlaceholder: Bool) -> DashboardEntry {
        DashboardEntry(
            date: data.lastUpdated,
            balance: data.totalBalance,
            monthIncome: data.monthIncome,
            monthExpense: data.monthExpense,
            monthNet: data.monthNet,
            monthName: data.monthName,
            last7Days: data.last7DaysExpenses,
            topCategories: data.topCategories,
            currencyCode: data.currencyCode,
            isPlaceholder: isPlaceholder
        )
    }
}

// MARK: - View

private struct DashboardWidgetView: View {
    let entry: DashboardEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            header
            monthSummary
            chartSection
            categoriesSection
        }
        .redacted(reason: entry.isPlaceholder ? .placeholder : [])
    }

    // MARK: - Header

    private var header: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 4) {
                Image(systemName: "chart.pie.fill")
                    .font(.caption2)
                    .foregroundStyle(Color.lanaAccent)
                Text("Lana")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                Text(entry.monthName)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            Text(WidgetCurrencyFormatter.compact(from: entry.balance, code: entry.currencyCode))
                .font(.title2.weight(.bold))
                .foregroundStyle(.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
        }
    }

    // MARK: - Month summary

    private var monthSummary: some View {
        HStack(spacing: 0) {
            statColumn(
                label: "Income",
                amount: entry.monthIncome,
                color: Color.lanaIncome
            )
            Spacer()
            statColumn(
                label: "Spent",
                amount: entry.monthExpense,
                color: Color.lanaExpense
            )
            Spacer()
            statColumn(
                label: "Net",
                amount: entry.monthNet,
                color: entry.monthNet >= 0 ? Color.lanaIncome : Color.lanaExpense
            )
        }
    }

    private func statColumn(label: String, amount: Decimal, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
            Text(WidgetCurrencyFormatter.compact(from: amount, code: entry.currencyCode))
                .font(.caption.weight(.semibold))
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
    }

    // MARK: - Chart

    private var chartSection: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Last 7 days")
                .font(.caption2)
                .foregroundStyle(.secondary)

            if entry.last7Days.allSatisfy({ $0.amount == 0 }) {
                Text("No spending recorded")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                    .frame(height: 60)
            } else {
                Chart(Array(entry.last7Days.enumerated()), id: \.offset) { _, day in
                    BarMark(
                        x: .value("Day", day.date, unit: .day),
                        y: .value("Amount", NSDecimalNumber(decimal: day.amount).doubleValue)
                    )
                    .foregroundStyle(Color.lanaAccent)
                    .cornerRadius(2)
                }
                .chartXAxis {
                    AxisMarks(values: .stride(by: .day, count: 2)) { _ in
                        AxisValueLabel(format: .dateTime.weekday(.abbreviated), centered: true)
                    }
                }
                .chartYAxis(.hidden)
                .frame(height: 60)
            }
        }
    }

    // MARK: - Categories

    private var categoriesSection: some View {
        VStack(alignment: .leading, spacing: 4) {
            if !entry.topCategories.isEmpty {
                ForEach(Array(entry.topCategories.prefix(3).enumerated()), id: \.offset) { _, cat in
                    HStack(spacing: 6) {
                        Image(systemName: cat.iconSymbol)
                            .font(.caption2)
                            .foregroundStyle(Color.widgetHex(cat.colorHex))
                            .frame(width: 14)
                        Text(cat.name)
                            .font(.caption2)
                            .foregroundStyle(.primary)
                            .lineLimit(1)
                        Spacer(minLength: 4)
                        Text(WidgetCurrencyFormatter.compact(from: cat.amount, code: entry.currencyCode))
                            .font(.caption2.weight(.medium))
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
    }
}
