//
//  BudgetFormView.swift
//  Lana
//
//  Sheet for creating and editing a category budget. Uses a system
//  Form for density (it is settings-shaped, like the recurring
//  template form).
//

import SwiftUI

struct BudgetFormView: View {
    @Environment(\.repositories) private var repositories
    @Environment(\.dismiss) private var dismiss

    @State private var viewModel: BudgetFormViewModel
    @State private var showingDeleteConfirm: Bool = false

    init(mode: BudgetFormViewModel.Mode = .create, repositories: LanaRepositories) {
        _viewModel = State(
            initialValue: BudgetFormViewModel(mode: mode, repositories: repositories)
        )
    }

    var body: some View {
        NavigationStack {
            Form {
                amountSection
                categorySection
                periodSection
                alertsSection
                notesSection
                if case .edit = viewModel.mode {
                    deleteSection
                }
            }
            .navigationTitle(navigationTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { toolbar }
            .task { await viewModel.load() }
            .confirmationDialog(
                "Delete this budget?",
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
        if case .edit = viewModel.mode { return "Edit budget" }
        return "New budget"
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

    private var amountSection: some View {
        Section {
            TextField("0", text: $viewModel.amountBuffer)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
        } header: {
            Text("Amount")
        }
    }

    private var categorySection: some View {
        Section {
            if viewModel.expenseCategories.isEmpty {
                Text("No categories available for this type.")
                    .font(.lanaCaption)
                    .foregroundStyle(Color.lanaSecondaryText)
            } else {
                Picker(selection: $viewModel.selectedCategoryID) {
                    Text("Select").tag(UUID?.none)
                    ForEach(viewModel.expenseCategories, id: \.id) { category in
                        Text(verbatim: category.name).tag(Optional(category.id))
                    }
                } label: {
                    Text("Category")
                }
            }
        }
    }

    private var periodSection: some View {
        Section {
            Picker(selection: $viewModel.period) {
                Text("Weekly").tag(BudgetPeriod.weekly)
                Text("Monthly").tag(BudgetPeriod.monthly)
            } label: {
                Text("Period")
            }
            .pickerStyle(.segmented)
            .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
        } header: {
            Text("Period")
        }
    }

    private var alertsSection: some View {
        Section {
            Toggle("Alert at 75%", isOn: $viewModel.alertAt75)
            Toggle("Alert at 90%", isOn: $viewModel.alertAt90)
            Toggle("Alert at 100%", isOn: $viewModel.alertAt100)
        } header: {
            Text("Alerts")
        } footer: {
            Text("A local notification fires the first time spending crosses each enabled threshold during the period.")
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

    private var deleteSection: some View {
        Section {
            Button(role: .destructive) {
                showingDeleteConfirm = true
            } label: {
                HStack {
                    Spacer()
                    Text("Delete budget")
                    Spacer()
                }
            }
        }
    }
}
