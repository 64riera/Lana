//
//  ReportsView.swift
//  Lana
//
//  Full analytics screen, pushed from the Dashboard's toolbar.
//  Sections: period picker, income vs expense bars, balance trend,
//  category donut, key metrics, insights, CSV export.
//
//  All data comes from `ReportsViewModel`, which delegates every
//  computation to `ReportCalculator`'s pure functions.
//

import Charts
import SwiftUI

struct ReportsView: View {
    @Environment(\.repositories) private var repositories

    @State private var viewModel: ReportsViewModel?
    @State private var showingShareSheet: Bool = false
    @State private var csvURL: URL?

    var body: some View {
        content
            .background(Color.lanaBackground)
            .navigationTitle("Reports")
            .navigationBarTitleDisplayMode(.large)
            .task {
                if viewModel == nil, let repositories {
                    viewModel = ReportsViewModel(repositories: repositories)
                }
                await viewModel?.reload()
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        exportCSV()
                    } label: {
                        Image(systemName: "square.and.arrow.up")
                    }
                }
            }
            .sheet(isPresented: $showingShareSheet) {
                if let csvURL {
                    ShareSheet(items: [csvURL])
                }
            }
    }

    @ViewBuilder
    private var content: some View {
        if let viewModel {
            if viewModel.loadError != nil {
                ErrorState(
                    title: "Could not load reports",
                    message: viewModel.loadError?.localizedDescription,
                    retryAction: { Task { await viewModel.reload() } }
                )
            } else {
                ScrollView {
                    VStack(spacing: LanaSpacing.lg) {
                        periodPicker(viewModel: viewModel)
                        incomeExpenseChart(viewModel: viewModel)
                        balanceTrendChart(viewModel: viewModel)
                        categoryDonut(viewModel: viewModel)
                        metricsCard(viewModel: viewModel)
                        insightsCard(viewModel: viewModel)
                    }
                    .padding(.horizontal, LanaSpacing.lg)
                    .padding(.bottom, LanaSpacing.xl)
                }
                .refreshable { await viewModel.reload() }
            }
        } else {
            LoadingView()
        }
    }

    // MARK: - Period picker

    private func periodPicker(viewModel: ReportsViewModel) -> some View {
        Picker(selection: Binding(
            get: { viewModel.selectedPeriod },
            set: { viewModel.selectedPeriod = $0 }
        )) {
            Text("Week").tag(ReportsViewModel.Period.week)
            Text("Month").tag(ReportsViewModel.Period.month)
            Text("Year").tag(ReportsViewModel.Period.year)
        } label: {
            Text("Period")
        }
        .labelsHidden()
        .pickerStyle(.segmented)
    }

    // MARK: - Income vs Expense

    private func incomeExpenseChart(viewModel: ReportsViewModel) -> some View {
        Card {
            VStack(alignment: .leading, spacing: LanaSpacing.md) {
                Text("Income vs expense")
                    .font(.lanaHeadline)
                    .foregroundStyle(Color.lanaPrimaryText)

                if viewModel.monthlyBars.isEmpty {
                    chartEmpty
                } else {
                    Chart(viewModel.monthlyBars) { bar in
                        BarMark(
                            x: .value("Month", bar.month, unit: .month),
                            y: .value("Amount", NSDecimalNumber(decimal: bar.income).doubleValue)
                        )
                        .foregroundStyle(Color.lanaIncome)
                        .position(by: .value("Type", "Income"))

                        BarMark(
                            x: .value("Month", bar.month, unit: .month),
                            y: .value("Amount", NSDecimalNumber(decimal: bar.expense).doubleValue)
                        )
                        .foregroundStyle(Color.lanaExpense)
                        .position(by: .value("Type", "Expense"))
                    }
                    .frame(height: 200)
                    .chartXAxis {
                        AxisMarks(values: .stride(by: .month)) { _ in
                            AxisValueLabel(format: .dateTime.month(.abbreviated), centered: true)
                        }
                    }
                    .chartForegroundStyleScale([
                        "Income": Color.lanaIncome,
                        "Expense": Color.lanaExpense,
                    ])
                }
            }
        }
    }

    // MARK: - Balance trend

    private func balanceTrendChart(viewModel: ReportsViewModel) -> some View {
        Card {
            VStack(alignment: .leading, spacing: LanaSpacing.md) {
                Text("Balance trend")
                    .font(.lanaHeadline)
                    .foregroundStyle(Color.lanaPrimaryText)

                if viewModel.balanceTrend.isEmpty {
                    chartEmpty
                } else {
                    Chart(viewModel.balanceTrend) { point in
                        LineMark(
                            x: .value("Date", point.date),
                            y: .value("Balance", NSDecimalNumber(decimal: point.balance).doubleValue)
                        )
                        .foregroundStyle(Color.lanaAccent)
                        .interpolationMethod(.catmullRom)

                        AreaMark(
                            x: .value("Date", point.date),
                            y: .value("Balance", NSDecimalNumber(decimal: point.balance).doubleValue)
                        )
                        .foregroundStyle(
                            .linearGradient(
                                colors: [Color.lanaAccent.opacity(0.3), .clear],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .interpolationMethod(.catmullRom)
                    }
                    .frame(height: 160)
                    .chartYAxis {
                        AxisMarks(position: .leading, values: .automatic(desiredCount: 3))
                    }
                }
            }
        }
    }

    // MARK: - Category donut

    private func categoryDonut(viewModel: ReportsViewModel) -> some View {
        Card {
            VStack(alignment: .leading, spacing: LanaSpacing.md) {
                Text("Spending by category")
                    .font(.lanaHeadline)
                    .foregroundStyle(Color.lanaPrimaryText)

                if viewModel.categorySlices.isEmpty {
                    Text("No categorized expenses in this period.")
                        .font(.lanaSubheadline)
                        .foregroundStyle(Color.lanaSecondaryText)
                } else {
                    HStack(alignment: .top, spacing: LanaSpacing.lg) {
                        Chart(viewModel.categorySlices) { slice in
                            SectorMark(
                                angle: .value("Amount", NSDecimalNumber(decimal: slice.amount).doubleValue),
                                innerRadius: .ratio(0.62),
                                angularInset: 1.5
                            )
                            .cornerRadius(LanaRadius.sm)
                            .foregroundStyle(Color.lanaHex(slice.colorHex))
                        }
                        .frame(width: 120, height: 120)

                        donutLegend(viewModel: viewModel)
                    }
                }
            }
        }
    }

    private func donutLegend(viewModel: ReportsViewModel) -> some View {
        let formatter = CurrencyFormatter(
            currencyCode: viewModel.displayCurrencyCode,
            locale: .current
        )
        return VStack(alignment: .leading, spacing: LanaSpacing.sm) {
            ForEach(viewModel.categorySlices) { slice in
                HStack(spacing: LanaSpacing.sm) {
                    Circle()
                        .fill(Color.lanaHex(slice.colorHex))
                        .frame(width: 10, height: 10)
                    Text(verbatim: slice.name)
                        .font(.lanaCaption)
                        .foregroundStyle(Color.lanaPrimaryText)
                        .lineLimit(1)
                    Spacer(minLength: LanaSpacing.xs)
                    Text(verbatim: formatter.compactString(from: slice.amount))
                        .font(.lanaCaptionEmphasis)
                        .foregroundStyle(Color.lanaSecondaryText)
                }
            }
        }
    }

    // MARK: - Metrics

    private func metricsCard(viewModel: ReportsViewModel) -> some View {
        let formatter = CurrencyFormatter(
            currencyCode: viewModel.displayCurrencyCode,
            locale: .current
        )
        return Card {
            VStack(alignment: .leading, spacing: LanaSpacing.md) {
                Text("Key metrics")
                    .font(.lanaHeadline)
                    .foregroundStyle(Color.lanaPrimaryText)

                if let m = viewModel.metrics {
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: LanaSpacing.md) {
                        metricCell(
                            title: "Savings rate",
                            value: "\(Int((m.savingsRate * 100).rounded()))%"
                        )
                        metricCell(
                            title: "Avg daily spend",
                            value: formatter.compactString(from: m.averageDailyExpense)
                        )
                        metricCell(
                            title: "Top category",
                            value: m.topCategoryName ?? "—"
                        )
                        metricCell(
                            title: "Biggest day",
                            value: m.highestSpendWeekday ?? "—"
                        )
                    }
                }
            }
        }
    }

    private func metricCell(title: LocalizedStringKey, value: String) -> some View {
        VStack(alignment: .leading, spacing: LanaSpacing.xxs) {
            Text(title)
                .font(.lanaCaption)
                .foregroundStyle(Color.lanaSecondaryText)
            Text(verbatim: value)
                .font(.lanaBodyEmphasis)
                .foregroundStyle(Color.lanaPrimaryText)
                .monospacedDigit()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Insights

    private func insightsCard(viewModel: ReportsViewModel) -> some View {
        Group {
            if !viewModel.insights.isEmpty {
                Card {
                    VStack(alignment: .leading, spacing: LanaSpacing.md) {
                        Text("Insights")
                            .font(.lanaHeadline)
                            .foregroundStyle(Color.lanaPrimaryText)
                        ForEach(viewModel.insights, id: \.text) { insight in
                            HStack(alignment: .top, spacing: LanaSpacing.sm) {
                                Image(systemName: "lightbulb.fill")
                                    .font(.caption)
                                    .foregroundStyle(Color.lanaWarning)
                                Text(verbatim: insight.text)
                                    .font(.lanaSubheadline)
                                    .foregroundStyle(Color.lanaPrimaryText)
                            }
                        }
                    }
                }
            }
        }
    }

    // MARK: - Empty state

    private var chartEmpty: some View {
        HStack {
            Spacer()
            Text("Not enough data for this period.")
                .font(.lanaSubheadline)
                .foregroundStyle(Color.lanaSecondaryText)
                .multilineTextAlignment(.center)
            Spacer()
        }
        .frame(height: 120)
    }

    // MARK: - CSV export

    private func exportCSV() {
        guard let viewModel else { return }
        let csv = viewModel.exportCSV()
        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("lana-export.csv")
        try? csv.write(to: tempURL, atomically: true, encoding: .utf8)
        csvURL = tempURL
        showingShareSheet = true
    }
}

// MARK: - Share sheet (UIActivityViewController wrapper)

private struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
