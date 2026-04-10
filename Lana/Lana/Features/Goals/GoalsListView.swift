//
//  GoalsListView.swift
//  Lana
//
//  Goals tab. Active goals show as cards with a progress ring,
//  current/target amounts, and the monthly savings rate needed.
//  Completed + abandoned goals live in a collapsible section below.
//

import SwiftUI

struct GoalsListView: View {
    @Environment(\.repositories) private var repositories

    @State private var viewModel: GoalsListViewModel?
    @State private var presentedSheet: Sheet?

    private enum Sheet: Identifiable {
        case create
        case edit(Goal)
        var id: String {
            switch self {
            case .create: "create"
            case let .edit(goal): "edit-\(goal.id)"
            }
        }
    }

    var body: some View {
        NavigationStack {
            content
                .background(Color.lanaBackground)
                .navigationTitle("Goals")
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
                        viewModel = GoalsListViewModel(repositories: repositories)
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
                            GoalFormView(mode: .create, repositories: repositories)
                        case let .edit(goal):
                            GoalFormView(mode: .edit(goal), repositories: repositories)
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
                    title: "Could not load goals",
                    message: viewModel.loadError?.localizedDescription,
                    retryAction: { Task { await viewModel.reload() } }
                )
            } else if viewModel.activeRows.isEmpty && viewModel.inactiveRows.isEmpty {
                emptyState
            } else {
                ScrollView {
                    LazyVStack(spacing: LanaSpacing.md) {
                        ForEach(viewModel.activeRows) { row in
                            Button { presentedSheet = .edit(row.goal) } label: {
                                GoalCard(row: row)
                            }
                            .buttonStyle(.plain)
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button(role: .destructive) {
                                    Task { await viewModel.delete(row.goal) }
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                        }

                        if !viewModel.inactiveRows.isEmpty {
                            inactiveSection(viewModel: viewModel)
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
            symbol: "target",
            title: "No goals yet",
            message: "Create a savings goal for a trip, an emergency fund, or a big purchase."
        )
    }

    private func inactiveSection(viewModel: GoalsListViewModel) -> some View {
        DisclosureGroup {
            ForEach(viewModel.inactiveRows) { row in
                Button { presentedSheet = .edit(row.goal) } label: {
                    GoalCard(row: row, compact: true)
                }
                .buttonStyle(.plain)
            }
        } label: {
            Text("Completed & abandoned")
                .font(.lanaSubheadlineEmphasis)
                .foregroundStyle(Color.lanaSecondaryText)
        }
    }
}

// MARK: - Goal card

private struct GoalCard: View {
    let row: GoalsListViewModel.Row
    var compact: Bool = false

    var body: some View {
        Card {
            HStack(spacing: LanaSpacing.lg) {
                GoalProgressRing(
                    fraction: row.progress.fraction,
                    tint: ringTint,
                    diameter: compact ? 56 : 80
                )

                VStack(alignment: .leading, spacing: LanaSpacing.xs) {
                    Text(verbatim: row.goal.name)
                        .font(.lanaBodyEmphasis)
                        .foregroundStyle(Color.lanaPrimaryText)
                        .lineLimit(1)

                    amountLine

                    if !compact, let monthly = row.progress.monthlySavingsNeeded, monthly > 0 {
                        monthlySavingsLabel(monthly)
                    }

                    if row.goal.status == .completed {
                        statusBadge("Completed", color: .lanaSuccess)
                    } else if row.goal.status == .abandoned {
                        statusBadge("Abandoned", color: .lanaSecondaryText)
                    }
                }
            }
        }
    }

    private var ringTint: Color {
        if row.progress.isComplete { return .lanaSuccess }
        if row.progress.fraction >= 0.5 { return .lanaIncome }
        return Color.lanaHex(row.goal.colorHex)
    }

    private var formatter: CurrencyFormatter {
        CurrencyFormatter(
            currencyCode: Locale.current.currency?.identifier ?? "USD",
            locale: .current
        )
    }

    private var amountLine: some View {
        let current = formatter.compactString(from: row.progress.current)
        let target = formatter.compactString(from: row.progress.target)
        return Text(verbatim: "\(current) / \(target)")
            .font(.lanaSubheadline)
            .foregroundStyle(Color.lanaSecondaryText)
            .monospacedDigit()
    }

    private func monthlySavingsLabel(_ amount: Decimal) -> some View {
        let text = formatter.compactString(from: amount)
        return Text(
            "\(Text(verbatim: text).fontWeight(.medium)) \(Text("per month to reach your goal"))"
        )
        .font(.lanaCaption)
        .foregroundStyle(Color.lanaSecondaryText)
    }

    private func statusBadge(_ title: LocalizedStringKey, color: Color) -> some View {
        Text(title)
            .font(.lanaCaptionEmphasis)
            .foregroundStyle(color)
    }
}
