//
//  AccountDetailView.swift
//  Lana
//
//  Detail screen for a single account. Shows the current balance,
//  credit card info (if applicable), and a chronological transaction
//  history grouped by day. Pushed from the accounts list.
//

import SwiftUI

struct AccountDetailView: View {
    @Environment(\.repositories) private var repositories

    @State private var viewModel: AccountDetailViewModel?
    @State private var showingEdit: Bool = false

    let account: Account

    var body: some View {
        content
            .background(Color.lanaBackground)
            .navigationTitle(account.name)
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingEdit = true
                    } label: {
                        Text("Edit")
                    }
                }
            }
            .task {
                if viewModel == nil, let repositories {
                    viewModel = AccountDetailViewModel(
                        account: account,
                        repositories: repositories
                    )
                }
                await viewModel?.reload()
            }
            .refreshable { await viewModel?.reload() }
            .sheet(isPresented: $showingEdit, onDismiss: {
                Task { await viewModel?.reload() }
            }) {
                if let repositories {
                    AccountFormView(mode: .edit(account), repositories: repositories)
                }
            }
    }

    @ViewBuilder
    private var content: some View {
        if let viewModel {
            ScrollView {
                VStack(spacing: LanaSpacing.lg) {
                    balanceCard(viewModel: viewModel)
                    if account.type == .credit {
                        creditCardInfo(viewModel: viewModel)
                    }
                    transactionHistory(viewModel: viewModel)
                }
                .padding(.horizontal, LanaSpacing.lg)
                .padding(.vertical, LanaSpacing.md)
            }
        } else {
            LoadingView()
        }
    }

    // MARK: - Balance card

    private func balanceCard(viewModel: AccountDetailViewModel) -> some View {
        let formatter = CurrencyFormatter(
            currencyCode: account.currencyCode,
            locale: .current
        )
        return Card {
            VStack(alignment: .leading, spacing: LanaSpacing.sm) {
                Text(account.type == .credit ? "Current debt" : "Balance")
                    .font(.lanaSubheadline)
                    .foregroundStyle(Color.lanaSecondaryText)
                Text(verbatim: formatter.string(from: viewModel.balance))
                    .font(.lanaAmountHero)
                    .foregroundStyle(
                        viewModel.balance >= 0
                            ? Color.lanaPrimaryText
                            : Color.lanaExpense
                    )
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    // MARK: - Credit card info

    private func creditCardInfo(viewModel: AccountDetailViewModel) -> some View {
        let formatter = CurrencyFormatter(
            currencyCode: account.currencyCode,
            locale: .current
        )
        return Card {
            VStack(alignment: .leading, spacing: LanaSpacing.md) {
                Text("Credit card details")
                    .font(.lanaHeadline)
                    .foregroundStyle(Color.lanaPrimaryText)

                LazyVGrid(
                    columns: [GridItem(.flexible()), GridItem(.flexible())],
                    spacing: LanaSpacing.md
                ) {
                    if account.creditLimit > 0 {
                        infoCell(
                            title: "Credit limit",
                            value: formatter.compactString(from: account.creditLimit)
                        )
                        infoCell(
                            title: "Available",
                            value: formatter.compactString(from: viewModel.availableCredit)
                        )
                        infoCell(
                            title: "Utilization",
                            value: "\(Int((viewModel.creditUtilization * 100).rounded()))%"
                        )
                    }
                    if let date = viewModel.nextCutoffDate {
                        infoCell(
                            title: "Next cutoff",
                            value: date.formatted(.dateTime.month(.abbreviated).day())
                        )
                    }
                    if let date = viewModel.nextPaymentDate {
                        infoCell(
                            title: "Payment due",
                            value: date.formatted(.dateTime.month(.abbreviated).day())
                        )
                    }
                }

                if account.creditLimit > 0 {
                    utilizationBar(fraction: viewModel.creditUtilization)
                }
            }
        }
    }

    private func infoCell(title: LocalizedStringKey, value: String) -> some View {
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

    private func utilizationBar(fraction: Double) -> some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.lanaFill)
                Capsule()
                    .fill(utilizationColor(fraction))
                    .frame(width: max(geo.size.width * min(fraction, 1), 0))
            }
        }
        .frame(height: 8)
        .clipShape(Capsule())
    }

    private func utilizationColor(_ fraction: Double) -> Color {
        switch fraction {
        case ..<0.5: .lanaAccent
        case ..<0.75: .lanaWarning
        default: .lanaExpense
        }
    }

    // MARK: - Transaction history

    @ViewBuilder
    private func transactionHistory(viewModel: AccountDetailViewModel) -> some View {
        if viewModel.transactions.isEmpty {
            Card {
                HStack {
                    Spacer()
                    Text("No transactions yet for this account.")
                        .font(.lanaSubheadline)
                        .foregroundStyle(Color.lanaSecondaryText)
                        .multilineTextAlignment(.center)
                    Spacer()
                }
                .frame(height: 80)
            }
        } else {
            VStack(alignment: .leading, spacing: LanaSpacing.md) {
                Text("History")
                    .font(.lanaHeadline)
                    .foregroundStyle(Color.lanaPrimaryText)
                    .padding(.leading, LanaSpacing.xs)

                ForEach(viewModel.groupedByDay, id: \.date) { group in
                    VStack(alignment: .leading, spacing: LanaSpacing.sm) {
                        Text(verbatim: group.date.formatted(.dateTime.weekday(.wide).month(.abbreviated).day()))
                            .font(.lanaCaption)
                            .foregroundStyle(Color.lanaSecondaryText)
                            .padding(.leading, LanaSpacing.xs)

                        ForEach(group.transactions, id: \.id) { tx in
                            transactionRow(tx)
                        }
                    }
                }
            }
        }
    }

    private func transactionRow(_ tx: Transaction) -> some View {
        let formatter = CurrencyFormatter(
            currencyCode: account.currencyCode,
            locale: .current
        )
        let isIncoming = tx.type == .income
            || (tx.type == .transfer && tx.transferDestination?.id == account.id)

        return Card {
            HStack(spacing: LanaSpacing.md) {
                if let category = tx.category {
                    CategoryIcon(
                        symbol: category.iconSymbol,
                        tint: Color.lanaHex(category.colorHex),
                        size: .small
                    )
                } else {
                    CategoryIcon(
                        symbol: tx.type == .transfer ? "arrow.left.arrow.right" : "circle.fill",
                        tint: .lanaSecondaryText,
                        size: .small
                    )
                }
                VStack(alignment: .leading, spacing: LanaSpacing.xxs) {
                    Text(verbatim: transactionLabel(tx))
                        .font(.lanaBody)
                        .foregroundStyle(Color.lanaPrimaryText)
                        .lineLimit(1)
                    if !tx.notes.isEmpty {
                        Text(verbatim: tx.notes)
                            .font(.lanaCaption)
                            .foregroundStyle(Color.lanaSecondaryText)
                            .lineLimit(1)
                    }
                }
                Spacer()
                Text(verbatim: "\(isIncoming ? "+" : "-")\(formatter.compactString(from: tx.amount))")
                    .font(.lanaBodyEmphasis)
                    .foregroundStyle(isIncoming ? Color.lanaIncome : Color.lanaExpense)
                    .monospacedDigit()
            }
        }
    }

    private func transactionLabel(_ tx: Transaction) -> String {
        switch tx.type {
        case .transfer:
            if tx.transferDestination?.id == account.id {
                return String(
                    format: String(localized: "Transfer from %@"),
                    tx.account?.name ?? String(localized: "Unknown")
                )
            }
            return String(
                format: String(localized: "Transfer to %@"),
                tx.transferDestination?.name ?? String(localized: "Unknown")
            )
        case .income:
            return tx.category?.name ?? String(localized: "Income")
        case .expense:
            return tx.category?.name ?? String(localized: "Expense")
        }
    }
}
