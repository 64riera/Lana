//
//  DebtsListView.swift
//  Lana
//
//  Debts screen, pushed from the Dashboard toolbar. Shows an
//  aggregate summary card, strategy toggle, active debts ordered by
//  the selected strategy, and a collapsible paid-off section.
//

import SwiftUI

struct DebtsListView: View {
    @Environment(\.repositories) private var repositories

    @State private var viewModel: DebtsListViewModel?
    @State private var presentedSheet: Sheet?

    private enum Sheet: Identifiable {
        case create
        case edit(Debt)
        var id: String {
            switch self {
            case .create: "create"
            case let .edit(debt): "edit-\(debt.id)"
            }
        }
    }

    var body: some View {
        content
            .background(Color.lanaBackground)
            .navigationTitle("Debts")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        HapticManager.shared.impact(.medium)
                        presentedSheet = .create
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .task {
                if viewModel == nil, let repositories {
                    viewModel = DebtsListViewModel(repositories: repositories)
                }
                await viewModel?.reload()
            }
            .refreshable { await viewModel?.reload() }
            .sheet(item: $presentedSheet, onDismiss: {
                Task { await viewModel?.reload() }
            }) { sheet in
                if let repositories {
                    switch sheet {
                    case .create:
                        DebtFormView(mode: .create, repositories: repositories)
                    case let .edit(debt):
                        DebtFormView(mode: .edit(debt), repositories: repositories)
                    }
                }
            }
    }

    @ViewBuilder
    private var content: some View {
        if let viewModel {
            if viewModel.loadError != nil {
                ErrorState(
                    title: "Could not load debts",
                    message: viewModel.loadError?.localizedDescription,
                    retryAction: { Task { await viewModel.reload() } }
                )
            } else if viewModel.activeRows.isEmpty && viewModel.paidOffRows.isEmpty {
                emptyState
            } else {
                ScrollView {
                    VStack(spacing: LanaSpacing.lg) {
                        if let summary = viewModel.summary, summary.debtCount > 0 {
                            summaryCard(summary)
                        }
                        strategyPicker(viewModel: viewModel)
                        activeSection(viewModel: viewModel)
                        if !viewModel.paidOffRows.isEmpty {
                            paidOffSection(viewModel: viewModel)
                        }
                    }
                    .padding(.horizontal, LanaSpacing.lg)
                    .padding(.vertical, LanaSpacing.md)
                }
            }
        } else {
            LoadingView()
        }
    }

    private var emptyState: some View {
        EmptyState(
            symbol: "chart.line.downtrend.xyaxis",
            title: "No debts tracked",
            message: "Add your loans, credit cards, or any liability to plan your payoff."
        )
    }

    // MARK: - Summary

    private func summaryCard(_ summary: DebtCalculator.DebtSummary) -> some View {
        let formatter = CurrencyFormatter(
            currencyCode: Locale.current.currency?.identifier ?? "USD",
            locale: .current
        )
        return Card {
            VStack(alignment: .leading, spacing: LanaSpacing.md) {
                Text("Total debt")
                    .font(.lanaSubheadline)
                    .foregroundStyle(Color.lanaSecondaryText)
                Text(verbatim: formatter.string(from: summary.totalBalance))
                    .font(.lanaAmountHero)
                    .foregroundStyle(Color.lanaExpense)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)

                HStack(spacing: LanaSpacing.xl) {
                    VStack(alignment: .leading, spacing: LanaSpacing.xxs) {
                        Text("Min. payments")
                            .font(.lanaCaption)
                            .foregroundStyle(Color.lanaSecondaryText)
                        Text(verbatim: formatter.compactString(from: summary.totalMinimumPayment))
                            .font(.lanaBodyEmphasis)
                            .foregroundStyle(Color.lanaPrimaryText)
                            .monospacedDigit()
                    }
                    VStack(alignment: .leading, spacing: LanaSpacing.xxs) {
                        Text("Monthly interest")
                            .font(.lanaCaption)
                            .foregroundStyle(Color.lanaSecondaryText)
                        Text(verbatim: formatter.compactString(from: summary.totalMonthlyInterest))
                            .font(.lanaBodyEmphasis)
                            .foregroundStyle(Color.lanaWarning)
                            .monospacedDigit()
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    // MARK: - Strategy picker

    private func strategyPicker(viewModel: DebtsListViewModel) -> some View {
        Picker(selection: Binding(
            get: { viewModel.displayStrategy },
            set: {
                viewModel.displayStrategy = $0
                Task { await viewModel.reload() }
            }
        )) {
            Text("Snowball").tag(DebtStrategy.snowball)
            Text("Avalanche").tag(DebtStrategy.avalanche)
        } label: {
            Text("Strategy")
        }
        .labelsHidden()
        .pickerStyle(.segmented)
    }

    // MARK: - Active debts

    private func activeSection(viewModel: DebtsListViewModel) -> some View {
        LazyVStack(spacing: LanaSpacing.md) {
            ForEach(viewModel.activeRows) { row in
                Button { presentedSheet = .edit(row.debt) } label: {
                    DebtCard(row: row)
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - Paid off

    private func paidOffSection(viewModel: DebtsListViewModel) -> some View {
        DisclosureGroup {
            ForEach(viewModel.paidOffRows) { row in
                Button { presentedSheet = .edit(row.debt) } label: {
                    DebtCard(row: row, compact: true)
                }
                .buttonStyle(.plain)
            }
        } label: {
            Text("Paid off")
                .font(.lanaSubheadlineEmphasis)
                .foregroundStyle(Color.lanaSecondaryText)
        }
    }
}

// MARK: - Debt card

private struct DebtCard: View {
    let row: DebtsListViewModel.Row
    var compact: Bool = false

    private var formatter: CurrencyFormatter {
        CurrencyFormatter(
            currencyCode: Locale.current.currency?.identifier ?? "USD",
            locale: .current
        )
    }

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: LanaSpacing.md) {
                HStack(spacing: LanaSpacing.md) {
                    CategoryIcon(
                        symbol: "banknote.fill",
                        tint: row.debt.paidOffAt != nil ? .lanaSuccess : .lanaExpense,
                        size: compact ? .small : .medium
                    )
                    VStack(alignment: .leading, spacing: LanaSpacing.xxs) {
                        Text(verbatim: row.debt.name)
                            .font(.lanaBodyEmphasis)
                            .foregroundStyle(Color.lanaPrimaryText)
                            .lineLimit(1)
                        if row.debt.annualInterestRate > 0 {
                            Text(verbatim: rateLabel)
                                .font(.lanaCaption)
                                .foregroundStyle(Color.lanaSecondaryText)
                        }
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: LanaSpacing.xxs) {
                        Text(verbatim: formatter.compactString(from: row.debt.currentBalance))
                            .font(.lanaBodyEmphasis)
                            .foregroundStyle(
                                row.debt.paidOffAt != nil ? Color.lanaSuccess : Color.lanaExpense
                            )
                            .monospacedDigit()
                        if !compact, let months = row.progress.monthsToPayoff, months > 0 {
                            Text(verbatim: monthsLabel(months))
                                .font(.lanaCaption)
                                .foregroundStyle(Color.lanaSecondaryText)
                        }
                    }
                }

                if !compact {
                    DebtProgressBar(fraction: row.progress.fraction)

                    HStack {
                        Text(verbatim: paidLabel)
                            .font(.lanaCaption)
                            .foregroundStyle(Color.lanaSecondaryText)
                        Spacer()
                        if let interest = row.progress.totalInterest, interest > 0 {
                            Text(verbatim: interestLabel(interest))
                                .font(.lanaCaption)
                                .foregroundStyle(Color.lanaWarning)
                        }
                    }
                }

                if row.debt.paidOffAt != nil {
                    Text("Paid off")
                        .font(.lanaCaptionEmphasis)
                        .foregroundStyle(Color.lanaSuccess)
                }
            }
        }
    }

    private var rateLabel: String {
        let rate = NSDecimalNumber(decimal: row.debt.annualInterestRate * 100).doubleValue
        return String(format: "%.1f%% APR", rate)
    }

    private func monthsLabel(_ months: Int) -> String {
        if months == 1 {
            return String(localized: "1 month left")
        }
        return String(format: String(localized: "%d months left"), months)
    }

    private var paidLabel: String {
        let paid = formatter.compactString(from: row.progress.paidDown)
        let total = formatter.compactString(from: row.debt.principal)
        return "\(paid) / \(total)"
    }

    private func interestLabel(_ interest: Decimal) -> String {
        String(
            format: String(localized: "%@ total interest"),
            formatter.compactString(from: interest)
        )
    }
}
