//
//  GoalFormView.swift
//  Lana
//
//  Sheet for creating and editing savings goals. System Form layout.
//  In edit mode it also exposes "Add funds", "Mark as abandoned",
//  and "Delete" actions so the user can manage the full lifecycle
//  from one surface.
//

import SwiftUI

struct GoalFormView: View {
    @Environment(\.dismiss) private var dismiss

    @State private var viewModel: GoalFormViewModel
    @State private var showingContribution: Bool = false
    @State private var showingAbandonConfirm: Bool = false
    @State private var showingDeleteConfirm: Bool = false

    init(mode: GoalFormViewModel.Mode = .create, repositories: LanaRepositories) {
        _viewModel = State(
            initialValue: GoalFormViewModel(mode: mode, repositories: repositories)
        )
    }

    var body: some View {
        NavigationStack {
            Form {
                detailsSection
                targetSection
                deadlineSection
                accountSection
                notesSection
                if case let .edit(goal) = viewModel.mode, goal.status == .active {
                    contributionSection
                    actionsSection
                }
            }
            .navigationTitle(navigationTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { toolbar }
            .task { await viewModel.load() }
            .alert(
                "Add funds",
                isPresented: $showingContribution
            ) {
                TextField("0", text: $viewModel.contributionBuffer)
                    .keyboardType(.decimalPad)
                Button("Add") {
                    Task { _ = await viewModel.contribute() }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Enter the amount to add toward this goal.")
            }
            .confirmationDialog(
                "Abandon this goal?",
                isPresented: $showingAbandonConfirm,
                titleVisibility: .visible
            ) {
                Button("Abandon", role: .destructive) {
                    Task { if await viewModel.abandon() { dismiss() } }
                }
                Button("Cancel", role: .cancel) {}
            }
            .confirmationDialog(
                "Delete this goal?",
                isPresented: $showingDeleteConfirm,
                titleVisibility: .visible
            ) {
                Button("Delete", role: .destructive) {
                    Task { if await viewModel.delete() { dismiss() } }
                }
                Button("Cancel", role: .cancel) {}
            }
        }
    }

    private var navigationTitle: LocalizedStringKey {
        if case .edit = viewModel.mode { return "Edit goal" }
        return "New goal"
    }

    @ToolbarContentBuilder
    private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            Button("Cancel") { dismiss() }
        }
        ToolbarItem(placement: .confirmationAction) {
            Button("Save") {
                Task { if await viewModel.save() { dismiss() } }
            }
            .disabled(!viewModel.canSave || viewModel.isSaving)
        }
    }

    // MARK: - Sections

    private var detailsSection: some View {
        Section {
            TextField("Goal name", text: $viewModel.name)
            iconPicker
        } header: {
            Text("Details")
        }
    }

    private var iconPicker: some View {
        let icons = [
            "target", "car.fill", "airplane", "house.fill",
            "gift.fill", "graduationcap.fill", "heart.fill",
            "briefcase.fill", "gamecontroller.fill", "flag.fill",
        ]
        return ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: LanaSpacing.md) {
                ForEach(icons, id: \.self) { icon in
                    Button {
                        viewModel.iconSymbol = icon
                    } label: {
                        Image(systemName: icon)
                            .font(.title3)
                            .frame(width: 44, height: 44)
                            .background {
                                Circle()
                                    .fill(
                                        viewModel.iconSymbol == icon
                                            ? Color.lanaAccent.opacity(LanaOpacity.subtleTint)
                                            : Color.clear
                                    )
                            }
                            .foregroundStyle(
                                viewModel.iconSymbol == icon
                                    ? Color.lanaAccent
                                    : Color.lanaSecondaryText
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var targetSection: some View {
        Section {
            HStack {
                Text(verbatim: currencyCode)
                    .foregroundStyle(Color.lanaSecondaryText)
                TextField("0", text: $viewModel.targetAmountBuffer)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
            }
        } header: {
            Text("Target amount")
        }
    }

    private var currencyCode: String {
        viewModel.allAccounts.first?.currencyCode
            ?? Locale.current.currency?.identifier ?? "USD"
    }

    private var deadlineSection: some View {
        Section {
            Toggle("Set a deadline", isOn: $viewModel.hasDeadline)
            if viewModel.hasDeadline {
                DatePicker(
                    "Deadline",
                    selection: Binding(
                        get: { viewModel.deadline ?? Date() },
                        set: { viewModel.deadline = $0 }
                    ),
                    in: Date()...,
                    displayedComponents: [.date]
                )
            }
        }
    }

    private var accountSection: some View {
        Section {
            Picker(selection: $viewModel.selectedAccountID) {
                Text("None").tag(UUID?.none)
                ForEach(viewModel.allAccounts, id: \.id) { account in
                    Text(verbatim: account.name).tag(Optional(account.id))
                }
            } label: {
                Text("Linked account")
            }
        } footer: {
            Text("Optional. When set, the account balance is shown as the goal's progress.")
        }
    }

    private var notesSection: some View {
        Section {
            TextField("Add note", text: $viewModel.notes, axis: .vertical)
                .lineLimit(3...6)
        } header: {
            Text("Notes")
        }
    }

    private var contributionSection: some View {
        Section {
            Button {
                showingContribution = true
            } label: {
                Label("Add funds", systemImage: "plus.circle.fill")
            }
        }
    }

    private var actionsSection: some View {
        Section {
            Button(role: .destructive) {
                showingAbandonConfirm = true
            } label: {
                Label("Abandon goal", systemImage: "xmark.circle")
            }
            Button(role: .destructive) {
                showingDeleteConfirm = true
            } label: {
                Label("Delete goal", systemImage: "trash")
            }
        }
    }
}
