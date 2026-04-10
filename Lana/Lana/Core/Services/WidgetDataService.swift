//
//  WidgetDataService.swift
//  Lana
//
//  Computes widget-relevant data from repositories and writes it to
//  the shared App Group UserDefaults. The widget extension reads this
//  snapshot to build its timeline — no SwiftData access needed in the
//  widget process.
//
//  Called on every app activation (MainTabView .task) and after any
//  transaction/account mutation that could affect widget display.
//

import Foundation
import OSLog
import WidgetKit

@MainActor
enum WidgetDataService {
    private static let logger = Logger(subsystem: "sergio.Lana", category: "widgetData")

    /// Recomputes widget data from the current repository state and
    /// pushes it to the shared App Group UserDefaults. Also requests
    /// WidgetKit to reload all timelines.
    static func refresh(repositories: LanaRepositories) async {
        do {
            let accounts = try await repositories.account.fetchActive()
            let allTransactions = try await repositories.transaction.fetchAll()
            let categories = try await repositories.category.fetchAll()

            let now = Date()
            let calendar = Calendar.current

            // Month range
            let monthRange = DashboardViewModel.currentMonthRange(now: now, calendar: calendar)
            let monthTransactions = allTransactions.filter { monthRange.contains($0.date) }

            // Today range
            let startOfToday = calendar.startOfDay(for: now)
            let startOfTomorrow = calendar.date(byAdding: .day, value: 1, to: startOfToday) ?? now
            let todayTransactions = allTransactions.filter {
                $0.date >= startOfToday && $0.date < startOfTomorrow
            }

            // Totals
            let totalBalance = DashboardViewModel.totalBalance(
                accounts: accounts,
                allTransactions: allTransactions
            )
            let monthIncome = DashboardViewModel.sum(transactions: monthTransactions, of: .income)
            let monthExpense = DashboardViewModel.sum(transactions: monthTransactions, of: .expense)
            let todayExpense = todayTransactions
                .filter { $0.type == .expense }
                .reduce(Decimal(0)) { $0 + $1.amount }
            let todayCount = todayTransactions.filter { $0.type != .transfer }.count

            // Top category today
            let topCategoryToday = Self.topCategory(
                from: todayTransactions,
                categories: categories
            )

            // Top 3 categories this month
            let topCategories = DashboardViewModel.topExpenseCategories(
                from: monthTransactions,
                categories: categories,
                limit: 3
            ).map { cat in
                WidgetSnapshot.CategoryEntry(
                    name: cat.name,
                    iconSymbol: cat.iconSymbol,
                    colorHex: cat.colorHex,
                    amount: cat.amount
                )
            }

            // Last 7 days expenses
            let last7Days = Self.last7DaysExpenses(
                allTransactions: allTransactions,
                now: now,
                calendar: calendar
            )

            let currencyCode = accounts.first?.currencyCode ?? "USD"
            let monthName = now.formatted(.dateTime.month(.wide))

            let snapshot = WidgetSnapshot(
                totalBalance: totalBalance,
                monthIncome: monthIncome,
                monthExpense: monthExpense,
                monthNet: monthIncome - monthExpense,
                todayExpense: todayExpense,
                todayTransactionCount: todayCount,
                topCategoryToday: topCategoryToday,
                topCategories: topCategories,
                last7DaysExpenses: last7Days,
                currencyCode: currencyCode,
                monthName: monthName,
                lastUpdated: now
            )

            snapshot.write()
            WidgetCenter.shared.reloadAllTimelines()
        } catch {
            logger.error("Widget data refresh failed: \(String(reflecting: error), privacy: .public)")
        }
    }

    // MARK: - Helpers

    private static func topCategory(
        from transactions: [Transaction],
        categories: [Category]
    ) -> WidgetSnapshot.CategoryEntry? {
        var totals: [UUID: Decimal] = [:]
        for tx in transactions where tx.type == .expense {
            guard let cat = tx.category else { continue }
            totals[cat.id, default: 0] += tx.amount
        }
        guard let top = totals.max(by: { $0.value < $1.value }),
              let category = categories.first(where: { $0.id == top.key }) else {
            return nil
        }
        return WidgetSnapshot.CategoryEntry(
            name: category.name,
            iconSymbol: category.iconSymbol,
            colorHex: category.colorHex,
            amount: top.value
        )
    }

    private static func last7DaysExpenses(
        allTransactions: [Transaction],
        now: Date,
        calendar: Calendar
    ) -> [WidgetSnapshot.DayExpense] {
        let today = calendar.startOfDay(for: now)
        var result: [WidgetSnapshot.DayExpense] = []
        for offset in (0..<7).reversed() {
            guard let day = calendar.date(byAdding: .day, value: -offset, to: today) else { continue }
            let nextDay = calendar.date(byAdding: .day, value: 1, to: day) ?? day
            let amount = allTransactions
                .filter { $0.type == .expense && $0.date >= day && $0.date < nextDay }
                .reduce(Decimal(0)) { $0 + $1.amount }
            result.append(WidgetSnapshot.DayExpense(date: day, amount: amount))
        }
        return result
    }
}

// MARK: - Shared snapshot model

/// Value-type snapshot of widget-relevant data, serialized to the
/// App Group UserDefaults so the widget extension can read it without
/// touching SwiftData.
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

    // MARK: - Persistence

    static let appGroupID = "group.sergio.Lana"
    static let userDefaultsKey = "widgetSnapshot"

    static func read() -> WidgetSnapshot? {
        guard let defaults = UserDefaults(suiteName: appGroupID),
              let data = defaults.data(forKey: userDefaultsKey) else { return nil }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try? decoder.decode(WidgetSnapshot.self, from: data)
    }

    func write() {
        guard let defaults = UserDefaults(suiteName: Self.appGroupID) else { return }
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = .sortedKeys
        guard let data = try? encoder.encode(self) else { return }
        defaults.set(data, forKey: Self.userDefaultsKey)
    }
}
