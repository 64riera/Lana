//
//  ReportCalculator.swift
//  Lana
//
//  Pure analytics over a set of transactions and accounts. Every
//  function takes pre-fetched arrays and a date range — no SwiftData,
//  no SwiftUI. The reports view model calls these once after each
//  data load and caches the results.
//

import Foundation

enum ReportCalculator {
    // MARK: - Types

    /// One bar group in the income-vs-expense-by-month chart.
    struct MonthlyBar: Identifiable, Equatable {
        let month: Date   // first day of the month
        let income: Decimal
        let expense: Decimal
        var id: Date { month }
    }

    /// One point on the cumulative balance trend line.
    struct BalancePoint: Identifiable, Equatable {
        let date: Date
        let balance: Decimal
        var id: Date { date }
    }

    /// One slice in the category distribution donut.
    struct CategorySlice: Identifiable, Equatable {
        let categoryID: UUID
        let name: String
        let colorHex: String
        let amount: Decimal
        var id: UUID { categoryID }
    }

    /// Key metrics for a given period.
    struct Metrics: Equatable {
        let totalIncome: Decimal
        let totalExpense: Decimal
        let netSavings: Decimal
        /// (income - expense) / income. 0 when income is 0.
        let savingsRate: Double
        let averageDailyExpense: Decimal
        let topCategoryName: String?
        let highestSpendWeekday: String?
    }

    /// Simple previous-period comparison.
    struct Insight: Equatable {
        let text: String
    }

    // MARK: - Monthly income vs expense

    /// Groups transactions by calendar month and returns income +
    /// expense totals per month, sorted oldest first. Months without
    /// transactions are included with zeroes so the chart is
    /// continuous.
    static func monthlyBars(
        transactions: [Transaction],
        in range: Range<Date>,
        calendar: Calendar
    ) -> [MonthlyBar] {
        var bucket: [Date: (income: Decimal, expense: Decimal)] = [:]
        for tx in transactions where range.contains(tx.date) {
            let month = firstOfMonth(for: tx.date, calendar: calendar)
            var entry = bucket[month, default: (0, 0)]
            if tx.type == .income { entry.income += tx.amount }
            if tx.type == .expense { entry.expense += tx.amount }
            bucket[month] = entry
        }

        // Fill gaps.
        var cursor = firstOfMonth(for: range.lowerBound, calendar: calendar)
        let end = range.upperBound
        var result: [MonthlyBar] = []
        while cursor < end {
            let entry = bucket[cursor, default: (0, 0)]
            result.append(MonthlyBar(month: cursor, income: entry.income, expense: entry.expense))
            guard let next = calendar.date(byAdding: .month, value: 1, to: cursor) else { break }
            cursor = next
        }
        return result
    }

    // MARK: - Balance trend

    /// Running balance from `initialBalance` forward, one point per
    /// calendar day in `range`. Incomes add, expenses subtract,
    /// transfers are ignored.
    static func balanceTrend(
        initialBalance: Decimal,
        transactions: [Transaction],
        in range: Range<Date>,
        calendar: Calendar
    ) -> [BalancePoint] {
        // Pre-sort transactions by date for a single walk.
        let sorted = transactions
            .filter { range.contains($0.date) && $0.type != .transfer }
            .sorted { $0.date < $1.date }

        var balance = initialBalance
        var idx = 0
        var result: [BalancePoint] = []
        var day = calendar.startOfDay(for: range.lowerBound)
        let end = range.upperBound

        while day < end {
            let nextDay = calendar.date(byAdding: .day, value: 1, to: day) ?? end
            while idx < sorted.count, sorted[idx].date < nextDay {
                let tx = sorted[idx]
                balance += tx.type == .income ? tx.amount : -tx.amount
                idx += 1
            }
            result.append(BalancePoint(date: day, balance: balance))
            day = nextDay
        }
        return result
    }

    // MARK: - Category distribution

    /// Top expense categories by total, capped at `limit`. Same
    /// shape as `DashboardViewModel.topExpenseCategories` but
    /// parameterized for any range.
    static func categoryDistribution(
        transactions: [Transaction],
        in range: Range<Date>,
        limit: Int = 8
    ) -> [CategorySlice] {
        var totals: [UUID: (name: String, colorHex: String, amount: Decimal)] = [:]
        for tx in transactions where tx.type == .expense && range.contains(tx.date) {
            guard let cat = tx.category else { continue }
            var entry = totals[cat.id, default: (cat.name, cat.colorHex, 0)]
            entry.amount += tx.amount
            totals[cat.id] = entry
        }
        return totals.values
            .sorted { $0.amount > $1.amount }
            .prefix(limit)
            .map { CategorySlice(categoryID: UUID(), name: $0.name, colorHex: $0.colorHex, amount: $0.amount) }
    }

    // MARK: - Key metrics

    static func metrics(
        transactions: [Transaction],
        in range: Range<Date>,
        calendar: Calendar
    ) -> Metrics {
        let inRange = transactions.filter { range.contains($0.date) }
        let income = inRange.filter { $0.type == .income }.reduce(Decimal(0)) { $0 + $1.amount }
        let expense = inRange.filter { $0.type == .expense }.reduce(Decimal(0)) { $0 + $1.amount }
        let net = income - expense
        let savingsRate: Double = income > 0
            ? NSDecimalNumber(decimal: net).doubleValue / NSDecimalNumber(decimal: income).doubleValue
            : 0

        let days = max(calendar.dateComponents([.day], from: range.lowerBound, to: range.upperBound).day ?? 1, 1)
        let avgDaily = expense / Decimal(days)

        // Top category
        var catTotals: [UUID: (name: String, amount: Decimal)] = [:]
        for tx in inRange where tx.type == .expense {
            guard let cat = tx.category else { continue }
            catTotals[cat.id, default: (cat.name, 0)].amount += tx.amount
        }
        let topCat = catTotals.values.max(by: { $0.amount < $1.amount })?.name

        // Highest-spend weekday
        var weekdayTotals: [Int: Decimal] = [:]
        for tx in inRange where tx.type == .expense {
            let wd = calendar.component(.weekday, from: tx.date)
            weekdayTotals[wd, default: 0] += tx.amount
        }
        let topWeekday = weekdayTotals.max(by: { $0.value < $1.value })?.key
        let weekdayName: String? = topWeekday.map { wd in
            let symbols = calendar.weekdaySymbols
            return symbols[(wd - 1) % symbols.count]
        }

        return Metrics(
            totalIncome: income,
            totalExpense: expense,
            netSavings: net,
            savingsRate: savingsRate,
            averageDailyExpense: avgDaily,
            topCategoryName: topCat,
            highestSpendWeekday: weekdayName
        )
    }

    // MARK: - Insights (simple comparison)

    /// Compares current period metrics to the previous period of the
    /// same length and returns 1-2 natural-language insights.
    static func insights(
        current: Metrics,
        previous: Metrics
    ) -> [Insight] {
        var results: [Insight] = []

        if previous.totalExpense > 0 {
            let delta = current.totalExpense - previous.totalExpense
            let pct = Int((NSDecimalNumber(decimal: delta).doubleValue
                / NSDecimalNumber(decimal: previous.totalExpense).doubleValue * 100).rounded())
            if pct > 5 {
                results.append(Insight(
                    text: String(format: String(localized: "Spending is up %d%% vs the previous period."), pct)
                ))
            } else if pct < -5 {
                results.append(Insight(
                    text: String(format: String(localized: "Spending is down %d%% vs the previous period."), abs(pct))
                ))
            }
        }

        if current.savingsRate > 0 {
            let pct = Int((current.savingsRate * 100).rounded())
            results.append(Insight(
                text: String(format: String(localized: "You saved %d%% of your income this period."), pct)
            ))
        }

        return results
    }

    // MARK: - CSV export

    /// Renders `transactions` in the given `range` as a CSV string
    /// with a header row. Suitable for writing to a .csv file and
    /// sharing via the system share sheet.
    static func csv(
        transactions: [Transaction],
        in range: Range<Date>
    ) -> String {
        let header = "Date,Type,Amount,Category,Account,Notes"
        let rows = transactions
            .filter { range.contains($0.date) }
            .sorted { $0.date < $1.date }
            .map { tx in
                let date = tx.date.formatted(.iso8601.year().month().day())
                let type = tx.type.rawValue
                let amount = "\(tx.amount)"
                let category = tx.category?.name ?? ""
                let account = tx.account?.name ?? ""
                let notes = tx.notes
                    .replacingOccurrences(of: "\"", with: "\"\"")
                return "\(date),\(type),\(amount),\"\(category)\",\"\(account)\",\"\(notes)\""
            }
        return ([header] + rows).joined(separator: "\n")
    }

    // MARK: - Private helpers

    private static func firstOfMonth(for date: Date, calendar: Calendar) -> Date {
        let components = calendar.dateComponents([.year, .month], from: date)
        return calendar.date(from: components) ?? date
    }
}
