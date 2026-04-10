//
//  RecurringListView.swift
//  Lana
//
//  Recurring tab. Shows the user's saved templates with a monthly
//  baseline summary at the top. Active templates are listed first;
//  paused templates appear in their own section so users can spot
//  them and resume.
//
//  Tap a row to edit; swipe-left to delete. The plus button opens
//  the create sheet. The recurrence engine runs separately from
//  this view (in `MainTabView.task`) — the list does not generate
//  transactions itself, only displays templates.
//

import SwiftUI

struct RecurringListView: View {
    @Environment(\.repositories) private var repositories

    @State private var viewModel: RecurringListViewModel?
    @State private var presentedSheet: Sheet?

    private enum Sheet: Identifiable {
        case create
        case edit(RecurringTransaction)

        var id: String {
            switch self {
            case .create: "create"
            case let .edit(template): "edit-\(template.id)"
            }
        }
    }

    var body: some View {
        NavigationStack {
            content
                .background(Color.lanaBackground)
                .navigationTitle("Recurring")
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
                        viewModel = RecurringListViewModel(repositories: repositories)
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
                            RecurringFormView(mode: .create, repositories: repositories)
                        case let .edit(template):
                            RecurringFormView(
                                mode: .edit(template),
                                repositories: repositories
                            )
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
                    title: "Could not load recurring transactions",
                    message: viewModel.loadError?.localizedDescription,
                    retryAction: { Task { await viewModel.reload() } }
                )
            } else if viewModel.active.isEmpty && viewModel.paused.isEmpty {
                emptyState
            } else {
                ScrollView {
                    LazyVStack(spacing: LanaSpacing.lg) {
                        summaryCard(viewModel: viewModel)
                        if !viewModel.active.isEmpty {
                            section(
                                title: "Active",
                                templates: viewModel.active,
                                viewModel: viewModel
                            )
                        }
                        if !viewModel.paused.isEmpty {
                            section(
                                title: "Paused",
                                templates: viewModel.paused,
                                viewModel: viewModel
                            )
                        }
                    }
                    .padding(.horizontal, LanaSpacing.lg)
                    .padding(.top, LanaSpacing.md)
                    .padding(.bottom, LanaSpacing.xl)
                }
            }
        } else {
            LoadingView()
        }
    }

    private var emptyState: some View {
        EmptyState(
            symbol: "repeat.circle.fill",
            title: "No recurring transactions",
            message: "Add templates for rent, subscriptions, salary or anything that repeats."
        )
    }

    private func summaryCard(viewModel: RecurringListViewModel) -> some View {
        let formatter = CurrencyFormatter(currencyCode: currencyCode, locale: .current)
        return Card {
            VStack(alignment: .leading, spacing: LanaSpacing.md) {
                Text("Monthly baseline")
                    .font(.lanaHeadline)
                    .foregroundStyle(Color.lanaPrimaryText)
                HStack(spacing: LanaSpacing.lg) {
                    summaryStat(
                        title: "Income",
                        amount: viewModel.monthlyIncomeEquivalent,
                        kind: .income,
                        formatter: formatter
                    )
                    Divider().frame(height: 36)
                    summaryStat(
                        title: "Expense",
                        amount: viewModel.monthlyExpenseEquivalent,
                        kind: .expense,
                        formatter: formatter
                    )
                }
            }
        }
    }

    private func summaryStat(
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

    /// Best-effort currency code for the summary card. Uses the
    /// account on the first active template, falling back to the
    /// first paused, then to USD. Multi-currency totals are
    /// out of scope until Fase 15.
    private var currencyCode: String {
        guard let viewModel else { return "USD" }
        return viewModel.active.first?.account?.currencyCode
            ?? viewModel.paused.first?.account?.currencyCode
            ?? "USD"
    }

    private func section(
        title: LocalizedStringKey,
        templates: [RecurringTransaction],
        viewModel: RecurringListViewModel
    ) -> some View {
        VStack(alignment: .leading, spacing: LanaSpacing.sm) {
            Text(title)
                .font(.lanaSubheadlineEmphasis)
                .foregroundStyle(Color.lanaSecondaryText)
                .padding(.horizontal, LanaSpacing.xs)

            VStack(spacing: 0) {
                ForEach(Array(templates.enumerated()), id: \.element.id) { index, template in
                    Button {
                        presentedSheet = .edit(template)
                    } label: {
                        TemplateRow(template: template)
                    }
                    .buttonStyle(.plain)
                    .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                        Button(role: .destructive) {
                            Task { await viewModel.delete(template) }
                        } label: {
                            Label("Delete", systemImage: "trash")
                        }
                    }
                    if index < templates.count - 1 {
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
}

// MARK: - Template row

private struct TemplateRow: View {
    let template: RecurringTransaction

    var body: some View {
        HStack(spacing: LanaSpacing.md) {
            CategoryIcon(
                symbol: template.category?.iconSymbol ?? "repeat",
                tint: tintColor,
                size: .medium
            )

            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: template.name)
                    .font(.lanaBody)
                    .foregroundStyle(Color.lanaPrimaryText)
                    .lineLimit(1)
                Text(verbatim: subtitle)
                    .font(.lanaCaption)
                    .foregroundStyle(Color.lanaSecondaryText)
                    .lineLimit(1)
            }

            Spacer()

            AmountText(
                amount: template.amount,
                kind: template.type == .income ? .income : .expense,
                formatter: rowFormatter,
                size: .small,
                showSign: false
            )
        }
        .padding(LanaSpacing.lg)
        .contentShape(Rectangle())
    }

    private var tintColor: Color {
        if let hex = template.category?.colorHex { return Color.lanaHex(hex) }
        return .lanaAccent
    }

    private var subtitle: String {
        let frequencyText = frequencyLabel(template.frequency)
        let nextText = template.nextDueDate.formatted(.dateTime.day().month(.abbreviated))
        if template.isPaused { return String(localized: "Paused") }
        return "\(frequencyText) · \(String(localized: "Next")) \(nextText)"
    }

    private func frequencyLabel(_ frequency: RecurringFrequency) -> String {
        switch frequency {
        case .daily: String(localized: "Daily")
        case .weekly: String(localized: "Weekly")
        case .biweekly: String(localized: "Biweekly")
        case .monthly: String(localized: "Monthly")
        case .yearly: String(localized: "Yearly")
        }
    }

    private var rowFormatter: CurrencyFormatter {
        CurrencyFormatter(
            currencyCode: template.account?.currencyCode ?? "USD",
            locale: .current
        )
    }
}
