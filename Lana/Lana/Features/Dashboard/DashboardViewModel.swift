//
//  DashboardViewModel.swift
//  Lana
//
//  Backs the home dashboard. Loads accounts and the current month's
//  transactions, then derives the numbers the dashboard displays:
//   - total balance across all active accounts
//   - this month's income, expense, and net
//   - daily expense series for the bar chart
//   - top 5 expense categories for the donut chart
//
//  All derivations are pure static functions. The view model is a
//  thin coordinator that fetches and caches; the math has no
//  dependency on SwiftUI or SwiftData and is unit-tested directly.
//
//  Why everything is computed in memory:
//   - The personal-finance dataset for one user fits comfortably
//     (thousands of transactions, not millions). A full month scan
//     is negligible and avoids juggling complex SwiftData predicates.
//   - Keeping the math out of #Predicate sidesteps the known
//     limitations around enum equality and optional relationships.
//

import Foundation
import OSLog

@MainActor
@Observable
final class DashboardViewModel {
    /// One bar in the daily expense chart.
    struct DailyExpense: Identifiable, Equatable {
        let day: Date
        let amount: Decimal
        var id: Date { day }
    }

    /// One slice in the top-categories donut.
    struct CategoryTotal: Identifiable, Equatable {
        let categoryID: UUID
        let name: String
        let colorHex: String
        let iconSymbol: String
        let amount: Decimal
        var id: UUID { categoryID }
    }

    /// One row in the dashboard's "Budgets at risk" card. Joins the
    /// budget's category name to its current-period progress.
    struct BudgetSnapshot: Identifiable, Equatable {
        let budgetID: UUID
        let categoryName: String
        let colorHex: String
        let fraction: Double
        var id: UUID { budgetID }
    }

    private(set) var totalBalance: Decimal = 0
    private(set) var monthIncome: Decimal = 0
    private(set) var monthExpense: Decimal = 0
    private(set) var monthNet: Decimal = 0
    private(set) var dailyExpenses: [DailyExpense] = []
    private(set) var topCategories: [CategoryTotal] = []
    private(set) var topBudgets: [BudgetSnapshot] = []
    private(set) var streakState: StreakState = .none
    private(set) var isLoading: Bool = false
    private(set) var loadError: Error?

    /// Currency code shown on the header amount. Picked from the
    /// first active account so the dashboard speaks the user's
    /// primary currency. Multi-currency support is a Fase 15
    /// concern; until then we display amounts as if everything
    /// shared this code.
    private(set) var displayCurrencyCode: String = "USD"

    private let repositories: LanaRepositories
    private let calendar: Calendar
    private let streakService: StreakService?
    private let logger = Logger(subsystem: "sergio.Lana", category: "dashboard")

    init(
        repositories: LanaRepositories,
        calendar: Calendar = .current,
        streakService: StreakService? = nil
    ) {
        self.repositories = repositories
        self.calendar = calendar
        self.streakService = streakService
    }

    /// Refreshes every dashboard slice from the repositories.
    /// Idempotent — safe to call from `.task`, `.refreshable`, and
    /// after every child sheet dismiss.
    func reload() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let accounts = try await repositories.account.fetchActive()
            let allTransactions = try await repositories.transaction.fetchAll()
            let categories = try await repositories.category.fetchAll()
            let budgets = try await repositories.budget.fetchAll()

            let monthRange = Self.currentMonthRange(now: Date(), calendar: calendar)
            let monthTransactions = allTransactions.filter {
                monthRange.contains($0.date)
            }

            totalBalance = Self.totalBalance(
                accounts: accounts,
                allTransactions: allTransactions
            )
            monthIncome = Self.sum(transactions: monthTransactions, of: .income)
            monthExpense = Self.sum(transactions: monthTransactions, of: .expense)
            monthNet = monthIncome - monthExpense
            dailyExpenses = Self.dailyExpenses(
                in: monthRange,
                transactions: monthTransactions,
                calendar: calendar
            )
            topCategories = Self.topExpenseCategories(
                from: monthTransactions,
                categories: categories,
                limit: 5
            )
            topBudgets = Self.topBudgets(
                budgets: budgets,
                allTransactions: allTransactions,
                now: Date(),
                calendar: calendar,
                limit: 3
            )
            displayCurrencyCode = accounts.first?.currencyCode ?? displayCurrencyCode

            if let streakService {
                // One-time rebuild for existing installs that pre-date
                // the streak feature.
                await streakService.rebuildFromHistory(
                    using: repositories.transaction
                )
                streakState = streakService.streakState()
            }

            loadError = nil
        } catch {
            loadError = error
            logger.error("Dashboard reload failed: \(String(reflecting: error), privacy: .public)")
        }
    }

    // MARK: - Pure calculators (testable)

    /// Sum of `initialBalance` across `accounts`, plus the net effect
    /// of every income/expense ever recorded. Transfers cancel out
    /// across the user's own accounts so they are excluded from this
    /// total — including them would double-count.
    static func totalBalance(
        accounts: [Account],
        allTransactions: [Transaction]
    ) -> Decimal {
        let initial = accounts.reduce(Decimal(0)) { $0 + $1.initialBalance }
        let income = sum(transactions: allTransactions, of: .income)
        let expense = sum(transactions: allTransactions, of: .expense)
        return initial + income - expense
    }

    /// Half-open range from the first instant of the current month
    /// to the first instant of the next month. Used to filter
    /// transactions for "this month" stats.
    static func currentMonthRange(now: Date, calendar: Calendar) -> Range<Date> {
        let startOfMonth = calendar.dateInterval(of: .month, for: now)?.start ?? now
        let nextMonth = calendar.date(byAdding: .month, value: 1, to: startOfMonth) ?? now
        return startOfMonth..<nextMonth
    }

    /// Total `amount` across the transactions whose `type` matches.
    static func sum(transactions: [Transaction], of type: TransactionType) -> Decimal {
        transactions
            .filter { $0.type == type }
            .reduce(Decimal(0)) { $0 + $1.amount }
    }

    /// One bar per calendar day in the month range. Days with no
    /// expenses appear with `amount = 0` so the chart x-axis stays
    /// continuous and visually honest.
    static func dailyExpenses(
        in range: Range<Date>,
        transactions: [Transaction],
        calendar: Calendar
    ) -> [DailyExpense] {
        // Bucket expenses by start-of-day.
        var bucket: [Date: Decimal] = [:]
        for transaction in transactions where transaction.type == .expense {
            let day = calendar.startOfDay(for: transaction.date)
            bucket[day, default: 0] += transaction.amount
        }

        // Walk every day in range and emit either the bucket value
        // or zero. Stops at the day before `range.upperBound`.
        var result: [DailyExpense] = []
        var cursor = calendar.startOfDay(for: range.lowerBound)
        let end = range.upperBound
        while cursor < end {
            result.append(DailyExpense(day: cursor, amount: bucket[cursor] ?? 0))
            guard let next = calendar.date(byAdding: .day, value: 1, to: cursor) else { break }
            cursor = next
        }
        return result
    }

    /// Top budgets by current-period progress. Computes a snapshot
    /// for each budget and returns the highest-fraction `limit`
    /// entries — i.e. the budgets the user should worry about most.
    static func topBudgets(
        budgets: [Budget],
        allTransactions: [Transaction],
        now: Date,
        calendar: Calendar,
        limit: Int
    ) -> [BudgetSnapshot] {
        let snapshots = budgets.map { budget -> BudgetSnapshot in
            let progress = BudgetCalculator.progress(
                for: budget,
                in: allTransactions,
                now: now,
                calendar: calendar
            )
            return BudgetSnapshot(
                budgetID: budget.id,
                categoryName: budget.category?.name
                    ?? String(localized: "Uncategorized"),
                colorHex: budget.category?.colorHex ?? "0x6B7280",
                fraction: progress.fraction
            )
        }
        return snapshots
            .sorted { $0.fraction > $1.fraction }
            .prefix(limit)
            .map { $0 }
    }

    /// Top expense categories from `transactions`, joined to the
    /// `categories` list for display metadata. Sorted by amount
    /// descending and capped at `limit`. Transactions without a
    /// category are dropped.
    static func topExpenseCategories(
        from transactions: [Transaction],
        categories: [Category],
        limit: Int
    ) -> [CategoryTotal] {
        var totals: [UUID: Decimal] = [:]
        for transaction in transactions where transaction.type == .expense {
            guard let category = transaction.category else { continue }
            totals[category.id, default: 0] += transaction.amount
        }

        let sorted = totals.sorted { $0.value > $1.value }
        return sorted.prefix(limit).compactMap { entry -> CategoryTotal? in
            guard let category = categories.first(where: { $0.id == entry.key }) else {
                return nil
            }
            return CategoryTotal(
                categoryID: category.id,
                name: category.name,
                colorHex: category.colorHex,
                iconSymbol: category.iconSymbol,
                amount: entry.value
            )
        }
    }
}
