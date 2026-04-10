//
//  WidgetDataReader.swift
//  LanaWidgets
//
//  Mirror of WidgetSnapshot from the main app. The main app writes
//  this struct to the shared App Group UserDefaults; the widget reads
//  it here. Duplicated because the widget extension cannot import the
//  main app target — the struct is small and stable.
//

import Foundation

struct WidgetSnapshot: Codable, Sendable {
    let totalBalance: Decimal
    let monthIncome: Decimal
    let monthExpense: Decimal
    let monthNet: Decimal
    let todayExpense: Decimal
    let todayTransactionCount: Int
    let topCategoryToday: CategoryEntry?
    let topCategories: [CategoryEntry]
    let last7DaysExpenses: [DayExpense]
    let currencyCode: String
    let monthName: String
    let lastUpdated: Date

    struct CategoryEntry: Codable, Sendable {
        let name: String
        let iconSymbol: String
        let colorHex: String
        let amount: Decimal
    }

    struct DayExpense: Codable, Sendable {
        let date: Date
        let amount: Decimal
    }

    // MARK: - Reading

    static let appGroupID = "group.sergio.Lana"
    static let userDefaultsKey = "widgetSnapshot"

    static func read() -> WidgetSnapshot? {
        guard let defaults = UserDefaults(suiteName: appGroupID),
              let data = defaults.data(forKey: userDefaultsKey) else { return nil }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try? decoder.decode(WidgetSnapshot.self, from: data)
    }

    /// Placeholder data for widget previews and when no real data is
    /// available yet (before the user opens the app for the first time).
    static let placeholder = WidgetSnapshot(
        totalBalance: 12345,
        monthIncome: 5000,
        monthExpense: 3200,
        monthNet: 1800,
        todayExpense: 567,
        todayTransactionCount: 5,
        topCategoryToday: CategoryEntry(
            name: "Food",
            iconSymbol: "fork.knife",
            colorHex: "0xF59E0B",
            amount: 234
        ),
        topCategories: [
            CategoryEntry(name: "Food", iconSymbol: "fork.knife", colorHex: "0xF59E0B", amount: 890),
            CategoryEntry(name: "Transport", iconSymbol: "car.fill", colorHex: "0x3B82F6", amount: 456),
            CategoryEntry(name: "Home", iconSymbol: "house.fill", colorHex: "0x8B5CF6", amount: 234),
        ],
        last7DaysExpenses: (0..<7).reversed().map { offset in
            DayExpense(
                date: Calendar.current.date(byAdding: .day, value: -offset, to: Date()) ?? Date(),
                amount: Decimal(Int.random(in: 50...500))
            )
        },
        currencyCode: "USD",
        monthName: Date().formatted(.dateTime.month(.wide)),
        lastUpdated: Date()
    )
}

// MARK: - Currency formatting for widgets

/// Lightweight currency formatter for the widget extension. Avoids
/// importing the full CurrencyFormatter from the main app.
enum WidgetCurrencyFormatter {
    static func string(from amount: Decimal, code: String) -> String {
        amount.formatted(
            .currency(code: code)
                .locale(.current)
        )
    }

    static func compact(from amount: Decimal, code: String) -> String {
        let hasFraction = amount != amount.rounded(0)
        return amount.formatted(
            .currency(code: code)
                .locale(.current)
                .precision(.fractionLength(hasFraction ? 2 : 0))
        )
    }
}

private extension Decimal {
    func rounded(_ scale: Int) -> Decimal {
        var value = self
        var result = Decimal()
        NSDecimalRound(&result, &value, scale, .plain)
        return result
    }
}
