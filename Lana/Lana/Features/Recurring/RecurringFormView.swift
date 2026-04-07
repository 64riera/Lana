//
//  RecurringFormView.swift
//  Lana
//
//  Sheet for creating and editing recurring transaction templates.
//  Uses a system Form for density: this screen is settings-shaped
//  (10+ fields, mostly linear) so the standard grouped form fits
//  better than the calculator-style layout used for one-off
//  transactions.
//
//  The pause toggle is part of the form (instead of a swipe action
//  on the list) because users discover settings inside the editor
//  more reliably than hidden gestures.
//

import SwiftUI

struct RecurringFormView: View {
    @Environment(\.repositories) private var repositories
    @Environment(\.dismiss) private var dismiss

    @State private var viewModel: RecurringFormViewModel
    @State private var showingDeleteConfirm: Bool = false

    init(mode: RecurringFormViewModel.Mode = .create, repositories: LanaRepositories) {
        _viewModel = State(
            initialValue: RecurringFormViewModel(mode: mode, repositories: repositories)
        )
    }

    var body: some View {
        NavigationStack {
            Form {
                detailsSection
                amountSection
                scheduleSection
                accountSection
                categorySection
                reminderSection
                notesSection
                if case .edit = viewModel.mode {
                    pauseSection
                    deleteSection
                }
            }
            .navigationTitle(navigationTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { toolbarContent }
            .task { await viewModel.load() }
            .confirmationDialog(
                "Delete this template?",
                isPresented: $showingDeleteConfirm,
                titleVisibility: .visible
            ) {
                Button("Delete", role: .destructive) {
                    Task {
                        if await viewModel.delete() { dismiss() }
                    }
                }
                Button("Cancel", role: .cancel) {}
            }
        }
    }

    private var navigationTitle: LocalizedStringKey {
        if case .edit = viewModel.mode { return "Edit recurring" }
        return "New recurring"
    }

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            Button("Cancel") { dismiss() }
        }
        ToolbarItem(placement: .confirmationAction) {
            Button("Save") {
                Task {
                    if await viewModel.save() { dismiss() }
                }
            }
            .disabled(!viewModel.canSave || viewModel.isSaving)
        }
    }

    // MARK: - Sections

    private var detailsSection: some View {
        Section {
            TextField("Name", text: $viewModel.name)
            Picker(selection: $viewModel.type) {
                Text("Expense").tag(TransactionType.expense)
                Text("Income").tag(TransactionType.income)
            } label: {
                Text("Transaction type")
            }
            .pickerStyle(.segmented)
            .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
        } header: {
            Text("Details")
        }
    }

    private var amountSection: some View {
        Section {
            HStack {
                Text(verbatim: amountCurrencyCode)
                    .foregroundStyle(Color.lanaSecondaryText)
                TextField(
                    "0",
                    text: $viewModel.amountBuffer
                )
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
            }
        } header: {
            Text("Amount")
        }
    }

    private var amountCurrencyCode: String {
        viewModel.accounts
            .first { $0.id == viewModel.selectedAccountID }?
            .currencyCode ?? ""
    }

    private var scheduleSection: some View {
        Section {
            Picker("Frequency", selection: $viewModel.frequency) {
                Text("Daily").tag(RecurringFrequency.daily)
                Text("Weekly").tag(RecurringFrequency.weekly)
                Text("Biweekly").tag(RecurringFrequency.biweekly)
                Text("Monthly").tag(RecurringFrequency.monthly)
                Text("Yearly").tag(RecurringFrequency.yearly)
            }
            DatePicker(
                "Next due",
                selection: $viewModel.nextDueDate,
                displayedComponents: [.date]
            )
        } header: {
            Text("Schedule")
        }
    }

    private var accountSection: some View {
        Section {
            Picker(selection: $viewModel.selectedAccountID) {
                ForEach(viewModel.accounts, id: \.id) { account in
                    Text(verbatim: account.name).tag(Optional(account.id))
                }
            } label: {
                Text("Account")
            }
        }
    }

    private var categorySection: some View {
        Section {
            if viewModel.categoriesForSelectedType.isEmpty {
                Text("No categories available for this type.")
                    .font(.lanaCaption)
                    .foregroundStyle(Color.lanaSecondaryText)
            } else {
                Picker(selection: $viewModel.selectedCategoryID) {
                    Text("Select").tag(UUID?.none)
                    ForEach(viewModel.categoriesForSelectedType, id: \.id) { category in
                        Text(verbatim: category.name).tag(Optional(category.id))
                    }
                } label: {
                    Text("Category")
                }
            }
        }
    }

    private var reminderSection: some View {
        Section {
            Stepper(value: $viewModel.notifyDaysBefore, in: 0...14) {
                HStack {
                    Text("Remind me")
                    Spacer()
                    Text(verbatim: reminderLabel)
                        .foregroundStyle(Color.lanaSecondaryText)
                }
            }
        } header: {
            Text("Reminder")
        } footer: {
            Text("A local notification fires the chosen number of days before the next due date. Set to 0 to disable.")
        }
    }

    private var reminderLabel: String {
        switch viewModel.notifyDaysBefore {
        case 0: String(localized: "Off")
        case 1: String(localized: "1 day before")
        default: String(format: String(localized: "%d days before"), viewModel.notifyDaysBefore)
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

    private var pauseSection: some View {
        Section {
            Toggle("Paused", isOn: $viewModel.isPaused)
        } footer: {
            Text("Paused templates do not generate new transactions until resumed.")
        }
    }

    private var deleteSection: some View {
        Section {
            Button(role: .destructive) {
                showingDeleteConfirm = true
            } label: {
                HStack {
                    Spacer()
                    Text("Delete template")
                    Spacer()
                }
            }
        }
    }
}
