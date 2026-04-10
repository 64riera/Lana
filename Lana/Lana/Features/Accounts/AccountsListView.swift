//
//  AccountsListView.swift
//  Lana
//
//  Lists all active accounts grouped by type, showing each account's
//  current balance. Tap to see the detail view; plus button to add
//  a new account. The net worth header aggregates accounts marked
//  "include in totals".
//

import SwiftUI

struct AccountsListView: View {
    @Environment(\.repositories) private var repositories

    @State private var viewModel: AccountsListViewModel?
    @State private var presentedSheet: Sheet?

    private enum Sheet: Identifiable {
        case create
        case edit(Account)

        var id: String {
            switch self {
            case .create: "create"
            case let .edit(account): "edit-\(account.id)"
            }
        }
    }

    var body: some View {
        content
            .background(Color.lanaBackground)
            .navigationTitle("Accounts")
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
                    viewModel = AccountsListViewModel(repositories: repositories)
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
                        AccountFormView(mode: .create, repositories: repositories)
                    case let .edit(account):
                        AccountFormView(mode: .edit(account), repositories: repositories)
                    }
                }
            }
    }

    @ViewBuilder
    private var content: some View {
        if let viewModel {
            if viewModel.loadError != nil {
                ErrorState(
                    title: "Could not load accounts",
                    message: viewModel.loadError?.localizedDescription,
                    retryAction: { Task { await viewModel.reload() } }
                )
            } else if viewModel.rows.isEmpty {
                emptyState
            } else {
                ScrollView {
                    VStack(spacing: LanaSpacing.lg) {
                        netWorthHeader(viewModel: viewModel)
                        ForEach(viewModel.groupedRows, id: \.type) { group in
                            accountSection(type: group.type, rows: group.rows)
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

    private func netWorthHeader(viewModel: AccountsListViewModel) -> some View {
        let formatter = CurrencyFormatter(
            currencyCode: viewModel.displayCurrencyCode,
            locale: .current
        )
        return Card {
            VStack(alignment: .leading, spacing: LanaSpacing.sm) {
                Text("Net worth")
                    .font(.lanaSubheadline)
                    .foregroundStyle(Color.lanaSecondaryText)
                Text(verbatim: formatter.string(from: viewModel.netWorth))
                    .font(.lanaAmountHero)
                    .foregroundStyle(Color.lanaPrimaryText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func accountSection(type: AccountType, rows: [AccountsListViewModel.Row]) -> some View {
        VStack(alignment: .leading, spacing: LanaSpacing.sm) {
            Text(type.displayName)
                .font(.lanaSubheadlineEmphasis)
                .foregroundStyle(Color.lanaSecondaryText)
                .padding(.leading, LanaSpacing.xs)

            VStack(spacing: LanaSpacing.sm) {
                ForEach(rows) { row in
                    NavigationLink {
                        AccountDetailView(account: row.account)
                    } label: {
                        AccountRow(row: row, currencyCode: viewModel?.displayCurrencyCode ?? "USD")
                    }
                    .buttonStyle(.plain)
                    .contextMenu {
                        Button {
                            presentedSheet = .edit(row.account)
                        } label: {
                            Label("Edit", systemImage: "pencil")
                        }
                    }
                }
            }
        }
    }

    private var emptyState: some View {
        EmptyState(
            symbol: "wallet.pass.fill",
            title: "No accounts yet",
            message: "Add your bank accounts, credit cards, and cash to start tracking."
        )
    }
}

// MARK: - Account row

private struct AccountRow: View {
    let row: AccountsListViewModel.Row
    let currencyCode: String

    private var formatter: CurrencyFormatter {
        CurrencyFormatter(currencyCode: currencyCode, locale: .current)
    }

    var body: some View {
        Card {
            HStack(spacing: LanaSpacing.md) {
                CategoryIcon(
                    symbol: row.account.iconSymbol,
                    tint: Color.lanaHex(row.account.colorHex),
                    size: .medium
                )
                VStack(alignment: .leading, spacing: LanaSpacing.xxs) {
                    Text(verbatim: row.account.name)
                        .font(.lanaBody)
                        .foregroundStyle(Color.lanaPrimaryText)
                    if row.account.type == .credit, row.account.creditLimit > 0 {
                        let utilization = AccountCalculator.creditUtilization(
                            balance: row.balance,
                            creditLimit: row.account.creditLimit
                        )
                        Text(verbatim: "\(Int((utilization * 100).rounded()))% used")
                            .font(.lanaCaption)
                            .foregroundStyle(utilizationColor(utilization))
                    }
                }
                Spacer()
                Text(verbatim: formatter.compactString(from: row.balance))
                    .font(.lanaBodyEmphasis)
                    .foregroundStyle(row.balance >= 0 ? Color.lanaPrimaryText : Color.lanaExpense)
                    .monospacedDigit()
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color.lanaQuaternaryText)
            }
        }
    }

    private func utilizationColor(_ fraction: Double) -> Color {
        switch fraction {
        case ..<0.5: .lanaSecondaryText
        case ..<0.75: .lanaWarning
        default: .lanaExpense
        }
    }
}
