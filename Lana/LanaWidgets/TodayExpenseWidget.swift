//
//  TodayExpenseWidget.swift
//  LanaWidgets
//
//  Medium widget showing today's total expenses and the top expense
//  category. Gives a quick sense of daily spending pace.
//

import SwiftUI
import WidgetKit

struct TodayExpenseWidget: Widget {
    let kind = "sergio.Lana.TodayExpense"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: TodayExpenseProvider()) { entry in
            TodayExpenseView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("Today's Expenses")
        .description("Today's spending and top category at a glance.")
        .supportedFamilies([.systemMedium])
    }
}

// MARK: - Timeline

struct TodayExpenseEntry: TimelineEntry {
    let date: Date
    let todayExpense: Decimal
    let transactionCount: Int
    let topCategory: WidgetSnapshot.CategoryEntry?
    let topCategories: [WidgetSnapshot.CategoryEntry]
    let currencyCode: String
    let isPlaceholder: Bool
}

struct TodayExpenseProvider: TimelineProvider {
    func placeholder(in context: Context) -> TodayExpenseEntry {
        entry(from: .placeholder, isPlaceholder: true)
    }

    func getSnapshot(in context: Context, completion: @escaping (TodayExpenseEntry) -> Void) {
        let data = WidgetSnapshot.read() ?? .placeholder
        completion(entry(from: data, isPlaceholder: context.isPreview))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<TodayExpenseEntry>) -> Void) {
        let data = WidgetSnapshot.read() ?? .placeholder
        let entry = entry(from: data, isPlaceholder: false)
        let nextUpdate = Calendar.current.date(byAdding: .minute, value: 30, to: Date()) ?? Date()
        completion(Timeline(entries: [entry], policy: .after(nextUpdate)))
    }

    private func entry(from data: WidgetSnapshot, isPlaceholder: Bool) -> TodayExpenseEntry {
        TodayExpenseEntry(
            date: data.lastUpdated,
            todayExpense: data.todayExpense,
            transactionCount: data.todayTransactionCount,
            topCategory: data.topCategoryToday,
            topCategories: data.topCategories,
            currencyCode: data.currencyCode,
            isPlaceholder: isPlaceholder
        )
    }
}

// MARK: - View

private struct TodayExpenseView: View {
    let entry: TodayExpenseEntry

    var body: some View {
        HStack(spacing: 12) {
            // Left: today's total
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 4) {
                    Image(systemName: "chart.pie.fill")
                        .font(.caption2)
                        .foregroundStyle(Color.lanaAccent)
                    Text("Today")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Text(WidgetCurrencyFormatter.compact(from: entry.todayExpense, code: entry.currencyCode))
                    .font(.title2.weight(.bold))
                    .foregroundStyle(Color.lanaExpense)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)

                Text("\(entry.transactionCount) transactions")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            // Right: top categories this month
            VStack(alignment: .leading, spacing: 6) {
                Text("Top categories")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)

                if entry.topCategories.isEmpty {
                    Text("No expenses yet")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                } else {
                    ForEach(Array(entry.topCategories.prefix(3).enumerated()), id: \.offset) { _, category in
                        categoryRow(category)
                    }
                }

                Spacer()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .redacted(reason: entry.isPlaceholder ? .placeholder : [])
    }

    private func categoryRow(_ category: WidgetSnapshot.CategoryEntry) -> some View {
        HStack(spacing: 4) {
            Image(systemName: category.iconSymbol)
                .font(.caption2)
                .foregroundStyle(Color.widgetHex(category.colorHex))
                .frame(width: 14)
            Text(category.name)
                .font(.caption2)
                .foregroundStyle(.primary)
                .lineLimit(1)
            Spacer(minLength: 2)
            Text(WidgetCurrencyFormatter.compact(from: category.amount, code: entry.currencyCode))
                .font(.caption2.weight(.medium))
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
    }
}
