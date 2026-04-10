//
//  ReportsViewModel.swift
//  Lana
//
//  Thin coordinator: loads accounts + transactions, builds the
//  current and previous date ranges from the selected period, and
//  delegates every computation to `ReportCalculator`.
//

import Foundation
import OSLog

@MainActor
@Observable
final class ReportsViewModel {
    enum Period: String, CaseIterable, Identifiable {
        case week
        case month
        case year
        var id: String { rawValue }
    }

    var selectedPeriod: Period = .month {
        didSet { Task { await reload() } }
    }

    // MARK: - Computed slices

    private(set) var monthlyBars: [ReportCalculator.MonthlyBar] = []
    private(set) var balanceTrend: [ReportCalculator.BalancePoint] = []
    private(set) var categorySlices: [ReportCalculator.CategorySlice] = []
    private(set) var metrics: ReportCalculator.Metrics?
    private(set) var insights: [ReportCalculator.Insight] = []
    private(set) var displayCurrencyCode: String = "USD"
    private(set) var isLoading: Bool = false
    private(set) var loadError: Error?

    /// Kept around for CSV export without re-fetching.
    private var allTransactions: [Transaction] = []
    private var currentRange: Range<Date> = Date()..<Date()

    private let repositories: LanaRepositories
    private let calendar: Calendar
    private let logger = Logger(subsystem: "sergio.Lana", category: "reports")

    init(repositories: LanaRepositories, calendar: Calendar = .current) {
        self.repositories = repositories
        self.calendar = calendar
    }

    func reload() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let accounts = try await repositories.account.fetchActive()
            allTransactions = try await repositories.transaction.fetchAll()
            displayCurrencyCode = accounts.first?.currencyCode ?? displayCurrencyCode

            let now = Date()
            currentRange = Self.range(for: selectedPeriod, now: now, calendar: calendar)
            let previousRange = Self.previousRange(
                for: selectedPeriod, now: now, calendar: calendar
            )

            let initialBalance = accounts.reduce(Decimal(0)) { $0 + $1.initialBalance }

            // For year period, show monthly bars for the year range.
            // For month/week, show a 12-month lookback.
            let barRange: Range<Date>
            if selectedPeriod == .year {
                barRange = currentRange
            } else {
                let yearAgo = calendar.date(byAdding: .month, value: -12, to: now) ?? now
                barRange = yearAgo..<(calendar.date(byAdding: .day, value: 1, to: now) ?? now)
            }
            monthlyBars = ReportCalculator.monthlyBars(
                transactions: allTransactions,
                in: barRange,
                calendar: calendar
            )

            balanceTrend = ReportCalculator.balanceTrend(
                initialBalance: initialBalance,
                transactions: allTransactions,
                in: currentRange,
                calendar: calendar
            )

            categorySlices = ReportCalculator.categoryDistribution(
                transactions: allTransactions,
                in: currentRange
            )

            let currentMetrics = ReportCalculator.metrics(
                transactions: allTransactions,
                in: currentRange,
                calendar: calendar
            )
            let previousMetrics = ReportCalculator.metrics(
                transactions: allTransactions,
                in: previousRange,
                calendar: calendar
            )
            metrics = currentMetrics
            insights = ReportCalculator.insights(
                current: currentMetrics,
                previous: previousMetrics
            )
            loadError = nil
        } catch {
            loadError = error
            logger.error("Reports reload failed: \(String(reflecting: error), privacy: .public)")
        }
    }

    /// CSV of the current period's transactions.
    func exportCSV() -> String {
        ReportCalculator.csv(transactions: allTransactions, in: currentRange)
    }

    // MARK: - Date ranges

    static func range(
        for period: Period,
        now: Date,
        calendar: Calendar
    ) -> Range<Date> {
        let component: Calendar.Component
        switch period {
        case .week: component = .weekOfYear
        case .month: component = .month
        case .year: component = .year
        }
        guard let interval = calendar.dateInterval(of: component, for: now) else {
            return now..<now
        }
        return interval.start..<interval.end
    }

    static func previousRange(
        for period: Period,
        now: Date,
        calendar: Calendar
    ) -> Range<Date> {
        let current = range(for: period, now: now, calendar: calendar)
        let offset: DateComponents
        switch period {
        case .week: offset = DateComponents(weekOfYear: -1)
        case .month: offset = DateComponents(month: -1)
        case .year: offset = DateComponents(year: -1)
        }
        guard let prevStart = calendar.date(byAdding: offset, to: current.lowerBound),
              let prevEnd = calendar.date(byAdding: offset, to: current.upperBound)
        else { return current }
        return prevStart..<prevEnd
    }
}
