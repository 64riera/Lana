//
//  LockScreenWidget.swift
//  LanaWidgets
//
//  Lock Screen accessory widget showing the total balance or today's
//  expense in the rectangular accessory slot.
//

import SwiftUI
import WidgetKit

struct LockScreenBalanceWidget: Widget {
    let kind = "sergio.Lana.LockScreenBalance"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: LockScreenProvider()) { entry in
            LockScreenView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("Balance")
        .description("Quick glance at your balance from the Lock Screen.")
        .supportedFamilies([.accessoryRectangular, .accessoryCircular, .accessoryInline])
    }
}

// MARK: - Timeline

struct LockScreenEntry: TimelineEntry {
    let date: Date
    let balance: Decimal
    let todayExpense: Decimal
    let currencyCode: String
    let isPlaceholder: Bool
}

struct LockScreenProvider: TimelineProvider {
    func placeholder(in context: Context) -> LockScreenEntry {
        entry(from: .placeholder, isPlaceholder: true)
    }

    func getSnapshot(in context: Context, completion: @escaping (LockScreenEntry) -> Void) {
        let data = WidgetSnapshot.read() ?? .placeholder
        completion(entry(from: data, isPlaceholder: context.isPreview))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<LockScreenEntry>) -> Void) {
        let data = WidgetSnapshot.read() ?? .placeholder
        let entry = entry(from: data, isPlaceholder: false)
        let nextUpdate = Calendar.current.date(byAdding: .minute, value: 30, to: Date()) ?? Date()
        completion(Timeline(entries: [entry], policy: .after(nextUpdate)))
    }

    private func entry(from data: WidgetSnapshot, isPlaceholder: Bool) -> LockScreenEntry {
        LockScreenEntry(
            date: data.lastUpdated,
            balance: data.totalBalance,
            todayExpense: data.todayExpense,
            currencyCode: data.currencyCode,
            isPlaceholder: isPlaceholder
        )
    }
}

// MARK: - Views

private struct LockScreenView: View {
    @Environment(\.widgetFamily) var family
    let entry: LockScreenEntry

    var body: some View {
        switch family {
        case .accessoryRectangular:
            rectangularView
        case .accessoryCircular:
            circularView
        case .accessoryInline:
            inlineView
        default:
            rectangularView
        }
    }

    private var rectangularView: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 4) {
                Image(systemName: "chart.pie.fill")
                    .font(.caption2)
                Text("Lana")
                    .font(.caption2.weight(.semibold))
            }
            .foregroundStyle(.secondary)

            Text(WidgetCurrencyFormatter.compact(from: entry.balance, code: entry.currencyCode))
                .font(.headline.weight(.bold))
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .privacySensitive()

            HStack(spacing: 2) {
                Image(systemName: "arrow.down.circle.fill")
                    .font(.caption2)
                Text("Today: \(WidgetCurrencyFormatter.compact(from: entry.todayExpense, code: entry.currencyCode))")
                    .font(.caption2)
            }
            .foregroundStyle(.secondary)
        }
        .redacted(reason: entry.isPlaceholder ? .placeholder : [])
    }

    private var circularView: some View {
        VStack(spacing: 2) {
            Image(systemName: "chart.pie.fill")
                .font(.caption)
            Text(WidgetCurrencyFormatter.compact(from: entry.balance, code: entry.currencyCode))
                .font(.caption2.weight(.bold))
                .lineLimit(1)
                .minimumScaleFactor(0.4)
                .privacySensitive()
        }
        .redacted(reason: entry.isPlaceholder ? .placeholder : [])
    }

    private var inlineView: some View {
        Text("Balance: \(WidgetCurrencyFormatter.compact(from: entry.balance, code: entry.currencyCode))")
            .privacySensitive()
            .redacted(reason: entry.isPlaceholder ? .placeholder : [])
    }
}
