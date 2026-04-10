//
//  BudgetsListView.swift
//  Lana
//
//  Budgets tab. Shows every budget the user has set up with its
//  current-period progress bar, percent consumed, and remaining
//  amount. Sorted by most-at-risk first so the things requiring
//  attention are always at the top.
//
//  Tap a row to edit; swipe-left to delete. The plus button opens
//  the create sheet. The alert service runs separately on app
//  launch — this view does not post notifications.
//

import SwiftUI

struct BudgetsListView: View {
    @Environment(\.repositories) private var repositories

    @State private var viewModel: BudgetsListViewModel?
    @State private var presentedSheet: Sheet?

    private enum Sheet: Identifiable {
        case create
        case edit(Budget)

        var id: String {
            switch self {
            case .create: "create"
            case let .edit(budget): "edit-\(budget.id)"
            }
        }
    }

    var body: some View {
        NavigationStack {
            content
                .background(Color.lanaBackground)
                .navigationTitle("Budgets")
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
                        viewModel = BudgetsListViewModel(repositories: repositories)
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
                            BudgetFormView(mode: .create, repositories: repositories)
                        case let .edit(budget):
                            BudgetFormView(mode: .edit(budget), repositories: repositories)
                        }
                    }
                }
        }
    }

    @ViewBuilder
    private var content: some View {
        if let viewModel {
            if viewModel.loadError != nil {
                ErrorState(
                    title: "Could not load budgets",
                    message: viewModel.loadError?.localizedDescription,
                    retryAction: { Task { await viewModel.reload() } }
                )
            } else if viewModel.rows.isEmpty {
                emptyState
            } else {
                ScrollView {
                    LazyVStack(spacing: LanaSpacing.md) {
                        ForEach(viewModel.rows) { row in
                            Button {
                                presentedSheet = .edit(row.budget)
                            } label: {
                                BudgetCard(row: row)
                            }
                            .buttonStyle(.plain)
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button(role: .destructive) {
                                    Task { await viewModel.delete(row.budget) }
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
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
            symbol: "chart.bar.fill",
            title: "No budgets yet",
            message: "Set monthly or weekly limits per category to keep spending on track."
        )
    }
}

// MARK: - Budget card

private struct BudgetCard: View {
    let row: BudgetsListViewModel.Row

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: LanaSpacing.md) {
                HStack(spacing: LanaSpacing.md) {
                    CategoryIcon(
                        symbol: row.budget.category?.iconSymbol ?? "chart.bar.fill",
                        tint: tintColor,
                        size: .medium
                    )
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: categoryName)
                            .font(.lanaBody)
                            .foregroundStyle(Color.lanaPrimaryText)
                        Text(periodLabel)
                            .font(.lanaCaption)
                            .foregroundStyle(Color.lanaSecondaryText)
                    }
                    Spacer()
                    Text(verbatim: percentLabel)
                        .font(.lanaSubheadlineEmphasis)
                        .foregroundStyle(percentColor)
                        .monospacedDigit()
                }

                BudgetProgressBar(fraction: row.progress.fraction)

                HStack {
                    Text(verbatim: spentLabel)
                        .font(.lanaCaption)
                        .foregroundStyle(Color.lanaSecondaryText)
                    Spacer()
                    Text(verbatim: remainingLabel)
                        .font(.lanaCaption)
                        .foregroundStyle(row.progress.isOverBudget ? Color.lanaExpense : Color.lanaSecondaryText)
                }
            }
        }
    }

    private var categoryName: String {
        row.budget.category?.name ?? String(localized: "Uncategorized")
    }

    private var tintColor: Color {
        if let hex = row.budget.category?.colorHex { return Color.lanaHex(hex) }
        return .lanaAccent
    }

    private var periodLabel: LocalizedStringKey {
        switch row.budget.period {
        case .weekly: "Weekly"
        case .monthly: "Monthly"
        }
    }

    private var formatter: CurrencyFormatter {
        // Budgets don't carry a currency code; we display them in
        // the user's primary currency, which we approximate from
        // the device locale until multi-currency lands.
        CurrencyFormatter(
            currencyCode: Locale.current.currency?.identifier ?? "USD",
            locale: .current
        )
    }

    private var percentLabel: String {
        let percent = Int((row.progress.fraction * 100).rounded())
        return "\(percent)%"
    }

    private var percentColor: Color {
        switch row.progress.fraction {
        case ..<0.75: .lanaPrimaryText
        case ..<0.90: .lanaWarning
        default: .lanaExpense
        }
    }

    private var spentLabel: String {
        let spent = formatter.compactString(from: row.progress.spent)
        let cap = formatter.compactString(from: row.budget.amount)
        return "\(spent) / \(cap)"
    }

    private var remainingLabel: String {
        if row.progress.isOverBudget {
            let over = row.progress.spent - row.budget.amount
            return String(
                format: String(localized: "%@ over"),
                formatter.compactString(from: over)
            )
        }
        let remaining = row.budget.amount - row.progress.spent
        return String(
            format: String(localized: "%@ left"),
            formatter.compactString(from: remaining)
        )
    }
}
