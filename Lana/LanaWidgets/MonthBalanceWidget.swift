//
//  MonthBalanceWidget.swift
//  LanaWidgets
//
//  Small widget showing the user's total balance and this month's
//  net change. The "at-a-glance" financial health check.
//

import SwiftUI
import WidgetKit

struct MonthBalanceWidget: Widget {
    let kind = "sergio.Lana.MonthBalance"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: MonthBalanceProvider()) { entry in
            MonthBalanceView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("Month Balance")
        .description("Your total balance and this month's change.")
        .supportedFamilies([.systemSmall])
    }
}

// MARK: - Timeline

struct MonthBalanceEntry: TimelineEntry {
    let date: Date
    let balance: Decimal
    let monthNet: Decimal
    let monthName: String
    let currencyCode: String
    let isPlaceholder: Bool
}

struct MonthBalanceProvider: TimelineProvider {
    func placeholder(in context: Context) -> MonthBalanceEntry {
        entry(from: .placeholder, isPlaceholder: true)
    }

    func getSnapshot(in context: Context, completion: @escaping (MonthBalanceEntry) -> Void) {
        let data = WidgetSnapshot.read() ?? .placeholder
        completion(entry(from: data, isPlaceholder: context.isPreview))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<MonthBalanceEntry>) -> Void) {
        let data = WidgetSnapshot.read() ?? .placeholder
        let entry = entry(from: data, isPlaceholder: false)
        // Refresh every 30 minutes; the main app also triggers
        // reloads on data changes.
        let nextUpdate = Calendar.current.date(byAdding: .minute, value: 30, to: Date()) ?? Date()
        completion(Timeline(entries: [entry], policy: .after(nextUpdate)))
    }

    private func entry(from data: WidgetSnapshot, isPlaceholder: Bool) -> MonthBalanceEntry {
        MonthBalanceEntry(
            date: data.lastUpdated,
            balance: data.totalBalance,
            monthNet: data.monthNet,
            monthName: data.monthName,
            currencyCode: data.currencyCode,
            isPlaceholder: isPlaceholder
        )
    }
}

// MARK: - View

private struct MonthBalanceView: View {
    let entry: MonthBalanceEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 4) {
                Image(systemName: "chart.pie.fill")
                    .font(.caption2)
                    .foregroundStyle(Color.lanaAccent)
                Text("Lana")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Text(WidgetCurrencyFormatter.compact(from: entry.balance, code: entry.currencyCode))
                .font(.title2.weight(.bold))
                .foregroundStyle(.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.5)

            HStack(spacing: 2) {
                Image(systemName: entry.monthNet >= 0 ? "arrow.up.right" : "arrow.down.right")
                    .font(.caption2.weight(.semibold))
                Text(WidgetCurrencyFormatter.compact(from: abs(entry.monthNet), code: entry.currencyCode))
                    .font(.caption2.weight(.medium))
            }
            .foregroundStyle(entry.monthNet >= 0 ? Color.lanaIncome : Color.lanaExpense)

            Text(entry.monthName)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .redacted(reason: entry.isPlaceholder ? .placeholder : [])
    }
}
