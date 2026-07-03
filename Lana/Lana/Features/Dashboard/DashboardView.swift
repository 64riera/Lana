//
//  DashboardView.swift
//  Lana
//
//  Home tab. The 3-second story:
//   1. Hero balance with the month-to-date delta.
//   2. This-month card (income, expense, net).
//   3. Daily expenses bar chart for the current month.
//   4. Top 5 expense categories with a donut + legend.
//   5. Quick add transaction (FAB).
//
//  Pull to refresh re-runs the view model. Every chart and number is
//  derived from pure functions on `DashboardViewModel`, so the UI
//  here only formats and lays out — no business logic.
//

import Charts
import SwiftUI

struct DashboardView: View {
    @Environment(\.repositories) private var repositories
    @Environment(\.isPremium) private var isPremium
    @Environment(\.streakService) private var streakService

    let lockManager: AppLockManager

    @State private var viewModel: DashboardViewModel?
    @State private var isPresentingNewTransaction: Bool = false
    @State private var aiInsight: AICategorizationService.MonthlyInsight?
    @State private var isLoadingInsight: Bool = false

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottomTrailing) {
                content
                floatingAddButton
            }
            .background(Color.lanaBackground)
            .navigationTitle("Overview")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    NavigationLink {
                        SettingsView(lockManager: lockManager)
                    } label: {
                        Image(systemName: "gearshape")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    HStack(spacing: LanaSpacing.lg) {
                        NavigationLink {
                            AccountsListView()
                        } label: {
                            Image(systemName: "wallet.pass.fill")
                        }
                        NavigationLink {
                            DebtsListView()
                        } label: {
                            Image(systemName: "chart.line.downtrend.xyaxis")
                        }
                        NavigationLink {
                            ReportsView()
                        } label: {
                            Image(systemName: "chart.xyaxis.line")
                        }
                    }
                }
            }
            .task {
                if viewModel == nil, let repositories {
                    viewModel = DashboardViewModel(
                        repositories: repositories,
                        streakService: streakService
                    )
                }
                await viewModel?.reload()
            }
            .refreshable {
                await viewModel?.reload()
                if isPremium { await loadAIInsight() }
            }
            .sheet(isPresented: $isPresentingNewTransaction, onDismiss: {
                Task { await viewModel?.reload() }
            }) {
                if let repositories {
                    TransactionFormView(mode: .create, repositories: repositories)
                }
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        if let viewModel, viewModel.loadError != nil {
            ErrorState(
                title: "Could not load dashboard",
                message: viewModel.loadError?.localizedDescription,
                retryAction: { Task { await viewModel.reload() } }
            )
        } else if let viewModel {
            ScrollView {
                VStack(spacing: LanaSpacing.lg) {
                    balanceHeader(viewModel: viewModel)
                    StreakCard(state: viewModel.streakState)
                    monthCard(viewModel: viewModel)
                    if !viewModel.topBudgets.isEmpty {
                        budgetsCard(viewModel: viewModel)
                    }
                    spendingChartCard(viewModel: viewModel)
                    topCategoriesCard(viewModel: viewModel)
                    if isPremium, let insight = aiInsight {
                        aiInsightCard(insight)
                    }
                }
                .padding(.horizontal, LanaSpacing.lg)
                .padding(.top, LanaSpacing.md)
                .padding(.bottom, 96)
            }
        } else {
            LoadingView()
        }
    }

    // MARK: - Sections

    private func balanceHeader(viewModel: DashboardViewModel) -> some View {
        let formatter = CurrencyFormatter(
            currencyCode: viewModel.displayCurrencyCode,
            locale: .current
        )
        return Card {
            VStack(alignment: .leading, spacing: LanaSpacing.sm) {
                Text("Total balance")
                    .font(.lanaSubheadline)
                    .foregroundStyle(Color.lanaSecondaryText)
                Text(verbatim: formatter.compactString(from: viewModel.totalBalance))
                    .font(.lanaAmountHero)
                    .foregroundStyle(Color.lanaPrimaryText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                deltaLine(net: viewModel.monthNet, formatter: formatter)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func deltaLine(net: Decimal, formatter: CurrencyFormatter) -> some View {
        let isPositive = net >= 0
        let symbol = isPositive ? "arrow.up.right" : "arrow.down.right"
        let color: Color = isPositive ? .lanaIncome : .lanaExpense
        let text = formatter.string(from: abs(net))
        return HStack(spacing: LanaSpacing.xs) {
            Image(systemName: symbol)
                .font(.caption.weight(.semibold))
            Text(verbatim: text)
                .font(.lanaSubheadlineEmphasis)
            Text("month to date")
                .font(.lanaSubheadline)
                .foregroundStyle(Color.lanaSecondaryText)
        }
        .foregroundStyle(color)
    }

    private func monthCard(viewModel: DashboardViewModel) -> some View {
        let formatter = CurrencyFormatter(
            currencyCode: viewModel.displayCurrencyCode,
            locale: .current
        )
        return Card {
            VStack(spacing: LanaSpacing.md) {
                HStack {
                    Text("This month")
                        .font(.lanaHeadline)
                        .foregroundStyle(Color.lanaPrimaryText)
                    Spacer()
                }

                HStack(spacing: LanaSpacing.lg) {
                    monthStat(
                        title: "Income",
                        amount: viewModel.monthIncome,
                        kind: .income,
                        formatter: formatter
                    )
                    Divider().frame(height: 36)
                    monthStat(
                        title: "Spent",
                        amount: viewModel.monthExpense,
                        kind: .expense,
                        formatter: formatter
                    )
                    Divider().frame(height: 36)
                    monthStat(
                        title: "Net",
                        amount: viewModel.monthNet,
                        kind: viewModel.monthNet >= 0 ? .income : .expense,
                        formatter: formatter
                    )
                }
            }
        }
    }

    private func monthStat(
        title: LocalizedStringKey,
        amount: Decimal,
        kind: AmountText.Kind,
        formatter: CurrencyFormatter
    ) -> some View {
        VStack(alignment: .leading, spacing: LanaSpacing.xxs) {
            Text(title)
                .font(.lanaCaption)
                .foregroundStyle(Color.lanaSecondaryText)
            AmountText(
                amount: amount,
                kind: kind,
                formatter: formatter,
                size: .small,
                showSign: false
            )
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func budgetsCard(viewModel: DashboardViewModel) -> some View {
        Card {
            VStack(alignment: .leading, spacing: LanaSpacing.md) {
                Text("Budgets to watch")
                    .font(.lanaHeadline)
                    .foregroundStyle(Color.lanaPrimaryText)

                VStack(spacing: LanaSpacing.md) {
                    ForEach(viewModel.topBudgets) { snapshot in
                        budgetSnapshotRow(snapshot)
                    }
                }
            }
        }
    }

    private func budgetSnapshotRow(_ snapshot: DashboardViewModel.BudgetSnapshot) -> some View {
        VStack(alignment: .leading, spacing: LanaSpacing.xs) {
            HStack {
                Circle()
                    .fill(Color.lanaHex(snapshot.colorHex))
                    .frame(width: 10, height: 10)
                Text(verbatim: snapshot.categoryName)
                    .font(.lanaSubheadline)
                    .foregroundStyle(Color.lanaPrimaryText)
                Spacer()
                Text(verbatim: "\(Int((snapshot.fraction * 100).rounded()))%")
                    .font(.lanaCaptionEmphasis)
                    .foregroundStyle(percentColor(snapshot.fraction))
                    .monospacedDigit()
            }
            BudgetProgressBar(fraction: snapshot.fraction)
        }
    }

    private func percentColor(_ fraction: Double) -> Color {
        switch fraction {
        case ..<0.75: .lanaSecondaryText
        case ..<0.90: .lanaWarning
        default: .lanaExpense
        }
    }

    private func spendingChartCard(viewModel: DashboardViewModel) -> some View {
        Card {
            VStack(alignment: .leading, spacing: LanaSpacing.md) {
                Text("Daily spending")
                    .font(.lanaHeadline)
                    .foregroundStyle(Color.lanaPrimaryText)

                if viewModel.dailyExpenses.allSatisfy({ $0.amount == 0 }) {
                    chartEmptyState
                } else {
                    Chart(viewModel.dailyExpenses) { entry in
                        BarMark(
                            x: .value("Day", entry.day, unit: .day),
                            y: .value("Amount", NSDecimalNumber(decimal: entry.amount).doubleValue)
                        )
                        .foregroundStyle(Color.lanaAccent)
                        .cornerRadius(LanaRadius.sm)
                    }
                    .frame(height: 160)
                    .chartXAxis {
                        AxisMarks(values: .stride(by: .day, count: 5)) { value in
                            AxisValueLabel(format: .dateTime.day(), centered: true)
                            AxisGridLine()
                        }
                    }
                    .chartYAxis {
                        AxisMarks(position: .leading, values: .automatic(desiredCount: 3))
                    }
                }
            }
        }
    }

    private var chartEmptyState: some View {
        HStack {
            Spacer()
            Text("No spending recorded yet this month.")
                .font(.lanaSubheadline)
                .foregroundStyle(Color.lanaSecondaryText)
                .multilineTextAlignment(.center)
            Spacer()
        }
        .frame(height: 160)
    }

    private func topCategoriesCard(viewModel: DashboardViewModel) -> some View {
        let formatter = CurrencyFormatter(
            currencyCode: viewModel.displayCurrencyCode,
            locale: .current
        )
        return Card {
            VStack(alignment: .leading, spacing: LanaSpacing.md) {
                Text("Top categories")
                    .font(.lanaHeadline)
                    .foregroundStyle(Color.lanaPrimaryText)

                if viewModel.topCategories.isEmpty {
                    Text("Categorized expenses will show up here.")
                        .font(.lanaSubheadline)
                        .foregroundStyle(Color.lanaSecondaryText)
                        .frame(maxWidth: .infinity, alignment: .leading)
                } else {
                    HStack(alignment: .top, spacing: LanaSpacing.lg) {
                        donut(viewModel.topCategories)
                            .frame(width: 120, height: 120)
                        legend(viewModel.topCategories, formatter: formatter)
                    }
                }
            }
        }
    }

    private func donut(_ categories: [DashboardViewModel.CategoryTotal]) -> some View {
        Chart(categories) { category in
            SectorMark(
                angle: .value("Amount", NSDecimalNumber(decimal: category.amount).doubleValue),
                innerRadius: .ratio(0.62),
                angularInset: 1.5
            )
            .cornerRadius(LanaRadius.sm)
            .foregroundStyle(Color.lanaHex(category.colorHex))
        }
    }

    private func legend(
        _ categories: [DashboardViewModel.CategoryTotal],
        formatter: CurrencyFormatter
    ) -> some View {
        VStack(alignment: .leading, spacing: LanaSpacing.sm) {
            ForEach(categories) { category in
                HStack(spacing: LanaSpacing.sm) {
                    Circle()
                        .fill(Color.lanaHex(category.colorHex))
                        .frame(width: 10, height: 10)
                    Text(verbatim: category.name)
                        .font(.lanaCaption)
                        .foregroundStyle(Color.lanaPrimaryText)
                        .lineLimit(1)
                    Spacer(minLength: LanaSpacing.xs)
                    Text(verbatim: formatter.compactString(from: category.amount))
                        .font(.lanaCaptionEmphasis)
                        .foregroundStyle(Color.lanaSecondaryText)
                }
            }
        }
    }

    private func aiInsightCard(_ insight: AICategorizationService.MonthlyInsight) -> some View {
        Card {
            VStack(alignment: .leading, spacing: LanaSpacing.md) {
                HStack(spacing: LanaSpacing.sm) {
                    Image(systemName: "brain.fill")
                        .foregroundStyle(Color.lanaAccent)
                    Text("AI Insights")
                        .font(.lanaHeadline)
                        .foregroundStyle(Color.lanaPrimaryText)
                }

                Text(verbatim: insight.summary)
                    .font(.lanaBody)
                    .foregroundStyle(Color.lanaPrimaryText)

                if !insight.highlights.isEmpty {
                    VStack(alignment: .leading, spacing: LanaSpacing.sm) {
                        ForEach(Array(insight.highlights.enumerated()), id: \.offset) { _, tip in
                            HStack(alignment: .top, spacing: LanaSpacing.sm) {
                                Image(systemName: "lightbulb.fill")
                                    .font(.caption)
                                    .foregroundStyle(Color.lanaWarning)
                                Text(verbatim: tip)
                                    .font(.lanaSubheadline)
                                    .foregroundStyle(Color.lanaSecondaryText)
                            }
                        }
                    }
                }
            }
        }
    }

    private var floatingAddButton: some View {
        Button {
            HapticManager.shared.impact(.medium)
            isPresentingNewTransaction = true
        } label: {
            Image(systemName: "plus")
                .font(.system(size: 24, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 60, height: 60)
                .background {
                    Circle()
                        .fill(Color.lanaAccent)
                        .shadow(color: .black.opacity(0.2), radius: 12, x: 0, y: 6)
                }
        }
        .buttonStyle(.plain)
        .padding(LanaSpacing.xl)
    }

    // MARK: - AI insight loading

    private func loadAIInsight() async {
        guard let viewModel, !isLoadingInsight else { return }
        // Only load if we have spending data and an API key.
        guard viewModel.monthExpense > 0,
              !UserDefaults.standard.string(forKey: "anthropicAPIKey").isNilOrEmpty
        else { return }

        isLoadingInsight = true
        defer { isLoadingInsight = false }

        let topCats = viewModel.topCategories.map { (name: $0.name, amount: $0.amount) }
        let txCount = viewModel.dailyExpenses.reduce(0) { $0 + ($1.amount > 0 ? 1 : 0) }

        do {
            aiInsight = try await AICategorizationService.generateMonthlyInsight(
                income: viewModel.monthIncome,
                expense: viewModel.monthExpense,
                topCategories: topCats,
                transactionCount: txCount,
                currencyCode: viewModel.displayCurrencyCode
            )
        } catch {
            // Non-fatal — insight is a nice-to-have.
        }
    }
}

private extension Optional where Wrapped == String {
    var isNilOrEmpty: Bool {
        switch self {
        case .none: true
        case let .some(value): value.isEmpty
        }
    }
}
