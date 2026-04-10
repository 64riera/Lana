//
//  TransactionsListView.swift
//  Lana
//
//  Post-onboarding home screen for Fase 4. Shows every transaction
//  grouped by day with per-day totals, an empty state on first
//  launch, and a floating + button that opens the new-transaction
//  sheet. Tapping a row opens the same sheet in edit mode.
//
//  Fase 5 will replace this as the home with the dashboard, and this
//  view will move to its own tab. The structure here is intentionally
//  light: navigation stack, list of cards, FAB. Search and filters
//  land in a later phase per the plan-doc.
//

import SwiftUI

struct TransactionsListView: View {
    @Environment(\.repositories) private var repositories

    @State private var viewModel: TransactionsListViewModel?
    @State private var presentedSheet: Sheet?

    private enum Sheet: Identifiable {
        case create
        case edit(Transaction)

        var id: String {
            switch self {
            case .create: "create"
            case let .edit(transaction): "edit-\(transaction.id)"
            }
        }
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottomTrailing) {
                content
                floatingAddButton
            }
            .background(Color.lanaBackground)
            .navigationTitle("Transactions")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink {
                        RecurringListView()
                    } label: {
                        Image(systemName: "repeat")
                    }
                }
            }
            .task {
                if viewModel == nil, let repositories {
                    viewModel = TransactionsListViewModel(repositories: repositories)
                }
                await viewModel?.reload()
            }
            .sheet(item: $presentedSheet, onDismiss: {
                Task { await viewModel?.reload() }
            }) { sheet in
                if let repositories {
                    switch sheet {
                    case .create:
                        TransactionFormView(mode: .create, repositories: repositories)
                    case let .edit(transaction):
                        TransactionFormView(
                            mode: .edit(transaction),
                            repositories: repositories
                        )
                    }
                }
            }
        }
    }

    // MARK: - Content states

    @ViewBuilder
    private var content: some View {
        if let viewModel {
            if viewModel.loadError != nil {
                ErrorState(
                    title: "Could not load transactions",
                    message: viewModel.loadError?.localizedDescription,
                    retryAction: { Task { await viewModel.reload() } }
                )
            } else if viewModel.groups.isEmpty {
                emptyState
            } else {
                groupedList(viewModel: viewModel)
            }
        } else {
            LoadingView()
        }
    }

    private var emptyState: some View {
        EmptyState(
            symbol: "tray",
            title: "No transactions yet",
            message: "Tap the plus button to record your first one."
        )
    }

    private func groupedList(viewModel: TransactionsListViewModel) -> some View {
        ScrollView {
            LazyVStack(spacing: LanaSpacing.lg, pinnedViews: []) {
                ForEach(viewModel.groups) { group in
                    daySection(group)
                }
            }
            .padding(.horizontal, LanaSpacing.lg)
            .padding(.top, LanaSpacing.md)
            .padding(.bottom, 96) // leave room for the FAB
        }
    }

    private func daySection(_ group: TransactionsListViewModel.DayGroup) -> some View {
        VStack(alignment: .leading, spacing: LanaSpacing.sm) {
            HStack {
                Text(verbatim: dayHeaderString(group.day))
                    .font(.lanaSubheadlineEmphasis)
                    .foregroundStyle(Color.lanaSecondaryText)
                Spacer()
                if group.expenseTotal > 0 {
                    AmountText(
                        amount: group.expenseTotal,
                        kind: .expense,
                        size: .small
                    )
                }
                if group.incomeTotal > 0 {
                    AmountText(
                        amount: group.incomeTotal,
                        kind: .income,
                        size: .small
                    )
                }
            }
            .padding(.horizontal, LanaSpacing.xs)

            VStack(spacing: 0) {
                ForEach(Array(group.transactions.enumerated()), id: \.element.id) { index, transaction in
                    Button {
                        presentedSheet = .edit(transaction)
                    } label: {
                        TransactionRow(transaction: transaction)
                    }
                    .buttonStyle(.plain)
                    .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                        Button(role: .destructive) {
                            Task { await viewModel?.delete(transaction) }
                        } label: {
                            Label("Delete", systemImage: "trash")
                        }
                    }
                    if index < group.transactions.count - 1 {
                        Divider().padding(.leading, 64)
                    }
                }
            }
            .background {
                RoundedRectangle(cornerRadius: LanaRadius.card, style: .continuous)
                    .fill(Color.lanaSecondaryBackground)
            }
        }
    }

    private func dayHeaderString(_ day: Date) -> String {
        let calendar = Calendar.current
        if calendar.isDateInToday(day) { return String(localized: "Today") }
        if calendar.isDateInYesterday(day) { return String(localized: "Yesterday") }
        return day.formatted(.dateTime.weekday(.wide).day().month(.wide))
    }

    // MARK: - Floating action button

    private var floatingAddButton: some View {
        Button {
            HapticManager.shared.impact(.medium)
            presentedSheet = .create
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
}

// MARK: - Transaction row
//
// One row inside a day section. Kept private to this file because it
// only makes sense in the list context — Fase 5's dashboard renders
// transactions with a different shape.

private struct TransactionRow: View {
    let transaction: Transaction

    var body: some View {
        HStack(spacing: LanaSpacing.md) {
            CategoryIcon(
                symbol: iconSymbol,
                tint: iconTint,
                size: .medium
            )

            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: title)
                    .font(.lanaBody)
                    .foregroundStyle(Color.lanaPrimaryText)
                    .lineLimit(1)
                if let subtitle {
                    Text(verbatim: subtitle)
                        .font(.lanaCaption)
                        .foregroundStyle(Color.lanaSecondaryText)
                        .lineLimit(1)
                }
            }

            Spacer()

            AmountText(
                amount: transaction.amount,
                kind: amountKind,
                size: .small,
                showSign: transaction.type != .transfer
            )
        }
        .padding(LanaSpacing.lg)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityDescription)
    }

    private var accessibilityDescription: String {
        let kind = switch transaction.type {
        case .income: String(localized: "Income")
        case .expense: String(localized: "Expense")
        case .transfer: String(localized: "Transfer")
        }
        let formatted = CurrencyFormatter.current.string(from: transaction.amount)
        return "\(kind), \(title), \(formatted)"
    }

    private var title: String {
        if transaction.type == .transfer {
            return String(localized: "Transfer")
        }
        return transaction.category?.name ?? String(localized: "Uncategorized")
    }

    private var subtitle: String? {
        if transaction.type == .transfer,
           let from = transaction.account?.name,
           let to = transaction.transferDestination?.name {
            return "\(from) → \(to)"
        }
        if !transaction.notes.isEmpty { return transaction.notes }
        return transaction.account?.name
    }

    private var iconSymbol: String {
        if transaction.type == .transfer { return "arrow.left.arrow.right" }
        return transaction.category?.iconSymbol ?? "questionmark"
    }

    private var iconTint: Color {
        if transaction.type == .transfer { return .lanaInfo }
        if let hex = transaction.category?.colorHex { return Color.lanaHex(hex) }
        return .lanaSecondaryText
    }

    private var amountKind: AmountText.Kind {
        switch transaction.type {
        case .income: .income
        case .expense: .expense
        case .transfer: .neutral
        }
    }
}
