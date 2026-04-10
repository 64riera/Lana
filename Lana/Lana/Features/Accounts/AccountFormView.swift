//
//  AccountFormView.swift
//  Lana
//
//  Sheet for creating and editing accounts. System Form layout.
//  Shows credit card-specific fields (limit, cutoff, payment day)
//  only when the account type is `.credit`.
//

import SwiftUI

struct AccountFormView: View {
    @Environment(\.dismiss) private var dismiss

    @State private var viewModel: AccountFormViewModel
    @State private var showingArchiveConfirm: Bool = false
    @State private var showingDeleteConfirm: Bool = false

    init(mode: AccountFormViewModel.Mode = .create, repositories: LanaRepositories) {
        _viewModel = State(
            initialValue: AccountFormViewModel(mode: mode, repositories: repositories)
        )
    }

    var body: some View {
        NavigationStack {
            Form {
                detailsSection
                balanceSection
                if viewModel.isCreditCard {
                    creditCardSection
                }
                optionsSection
                if case .edit = viewModel.mode {
                    actionsSection
                }
            }
            .navigationTitle(navigationTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { toolbar }
            .confirmationDialog(
                "Archive this account?",
                isPresented: $showingArchiveConfirm,
                titleVisibility: .visible
            ) {
                Button("Archive", role: .destructive) {
                    Task { if await viewModel.archive() { dismiss() } }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("The account will be hidden but its history preserved.")
            }
            .confirmationDialog(
                "Delete this account?",
                isPresented: $showingDeleteConfirm,
                titleVisibility: .visible
            ) {
                Button("Delete", role: .destructive) {
                    Task { if await viewModel.delete() { dismiss() } }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This will permanently delete the account and all its transactions.")
            }
        }
    }

    private var navigationTitle: LocalizedStringKey {
        if case .edit = viewModel.mode { return "Edit account" }
        return "New account"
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
            TextField("Account name", text: $viewModel.name)
            Picker(selection: $viewModel.type) {
                ForEach(AccountType.allCases, id: \.id) { accountType in
                    Label(accountType.displayName, systemImage: AccountCalculator.defaultIcon(for: accountType))
                        .tag(accountType)
                }
            } label: {
                Text("Account type")
            }
        } header: {
            Text("Details")
        }
    }

    private var balanceSection: some View {
        Section {
            HStack {
                Text(verbatim: viewModel.currencyCode)
                    .foregroundStyle(Color.lanaSecondaryText)
                TextField("0", text: $viewModel.initialBalanceBuffer)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
            }
        } header: {
            Text(viewModel.isCreditCard ? "Current debt" : "Initial balance")
        } footer: {
            if viewModel.isCreditCard {
                Text("Enter the amount you currently owe on this card.")
            }
        }
    }

    private var creditCardSection: some View {
        Section {
            HStack {
                Text(verbatim: viewModel.currencyCode)
                    .foregroundStyle(Color.lanaSecondaryText)
                TextField("0", text: $viewModel.creditLimitBuffer)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
            }
            Picker(selection: $viewModel.statementCutoffDay) {
                Text("Not set").tag(0)
                ForEach(1...28, id: \.self) { day in
                    Text(verbatim: "\(day)").tag(day)
                }
            } label: {
                Text("Statement cutoff day")
            }
            Picker(selection: $viewModel.paymentDueDay) {
                Text("Not set").tag(0)
                ForEach(1...28, id: \.self) { day in
                    Text(verbatim: "\(day)").tag(day)
                }
            } label: {
                Text("Payment due day")
            }
        } header: {
            Text("Credit card")
        }
    }

    private var optionsSection: some View {
        Section {
            Toggle("Include in totals", isOn: $viewModel.includeInTotals)
        } footer: {
            Text("When off, this account is excluded from your net worth on the dashboard.")
        }
    }

    private var actionsSection: some View {
        Section {
            Button(role: .destructive) {
                showingArchiveConfirm = true
            } label: {
                Label("Archive account", systemImage: "archivebox")
            }
            Button(role: .destructive) {
                showingDeleteConfirm = true
            } label: {
                Label("Delete account", systemImage: "trash")
            }
        }
    }
}

// MARK: - AccountType display helpers

extension AccountType {
    var displayName: LocalizedStringKey {
        switch self {
        case .cash: "Cash"
        case .debit: "Debit"
        case .credit: "Credit card"
        case .savings: "Savings"
        case .investment: "Investment"
        }
    }
}
