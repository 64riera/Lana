//
//  DebtFormView.swift
//  Lana
//
//  Sheet for creating and editing debts. System Form layout.
//  In edit mode exposes "Make a payment", payoff calculator, and
//  delete actions.
//

import SwiftUI

struct DebtFormView: View {
    @Environment(\.dismiss) private var dismiss

    @State private var viewModel: DebtFormViewModel
    @State private var showingPayment: Bool = false
    @State private var showingDeleteConfirm: Bool = false
    @State private var targetMonthsBuffer: String = "12"

    init(mode: DebtFormViewModel.Mode = .create, repositories: LanaRepositories) {
        _viewModel = State(
            initialValue: DebtFormViewModel(mode: mode, repositories: repositories)
        )
    }

    var body: some View {
        NavigationStack {
            Form {
                detailsSection
                amountsSection
                interestSection
                scheduleSection
                accountSection
                notesSection
                if case let .edit(debt) = viewModel.mode, debt.paidOffAt == nil {
                    payoffCalculatorSection
                    paymentSection
                }
                if case .edit = viewModel.mode {
                    deleteSection
                }
            }
            .navigationTitle(navigationTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { toolbar }
            .task { await viewModel.load() }
            .alert(
                "Record payment",
                isPresented: $showingPayment
            ) {
                TextField("0", text: $viewModel.paymentBuffer)
                    .keyboardType(.decimalPad)
                Button("Pay") {
                    Task { _ = await viewModel.makePayment() }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Enter the amount you paid toward this debt.")
            }
            .confirmationDialog(
                "Delete this debt?",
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
        if case .edit = viewModel.mode { return "Edit debt" }
        return "New debt"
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
            TextField("Debt name", text: $viewModel.name)
            Picker(selection: $viewModel.strategy) {
                Text("Snowball").tag(DebtStrategy.snowball)
                Text("Avalanche").tag(DebtStrategy.avalanche)
            } label: {
                Text("Strategy")
            }
        } header: {
            Text("Details")
        }
    }

    private var amountsSection: some View {
        Section {
            HStack {
                Text("Original amount")
                Spacer()
                TextField("0", text: $viewModel.principalBuffer)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
                    .frame(maxWidth: 140)
            }
            HStack {
                Text("Current balance")
                Spacer()
                TextField("0", text: $viewModel.currentBalanceBuffer)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
                    .frame(maxWidth: 140)
            }
            HStack {
                Text("Minimum payment")
                Spacer()
                TextField("0", text: $viewModel.minimumPaymentBuffer)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
                    .frame(maxWidth: 140)
            }
        } header: {
            Text("Amounts")
        }
    }

    private var interestSection: some View {
        Section {
            HStack {
                Text("Annual rate")
                Spacer()
                TextField("0", text: $viewModel.annualRateBuffer)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
                    .frame(maxWidth: 80)
                Text(verbatim: "%")
                    .foregroundStyle(Color.lanaSecondaryText)
            }
        } header: {
            Text("Interest")
        }
    }

    private var scheduleSection: some View {
        Section {
            Picker(selection: $viewModel.dueDayOfMonth) {
                ForEach(1...28, id: \.self) { day in
                    Text(verbatim: "\(day)").tag(day)
                }
            } label: {
                Text("Due day of month")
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
            Text("Optional. Link to a credit card or loan account for reference.")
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

    private var payoffCalculatorSection: some View {
        Section {
            HStack {
                Text("Pay off in")
                Spacer()
                TextField("12", text: $targetMonthsBuffer)
                    .keyboardType(.numberPad)
                    .multilineTextAlignment(.trailing)
                    .frame(maxWidth: 60)
                Text("months")
                    .foregroundStyle(Color.lanaSecondaryText)
            }
            if let targetMonths = Int(targetMonthsBuffer), targetMonths > 0 {
                let payment = DebtCalculator.paymentForTarget(
                    balance: viewModel.currentBalance,
                    annualRate: viewModel.annualRate,
                    targetMonths: targetMonths
                )
                if let payment {
                    HStack {
                        Text("Monthly payment needed")
                            .font(.lanaSubheadline)
                        Spacer()
                        Text(verbatim: formatter.compactString(from: payment))
                            .font(.lanaBodyEmphasis)
                            .foregroundStyle(Color.lanaAccent)
                            .monospacedDigit()
                    }
                }
            }
        } header: {
            Text("Payoff calculator")
        }
    }

    private var paymentSection: some View {
        Section {
            Button {
                showingPayment = true
            } label: {
                Label("Make a payment", systemImage: "banknote.fill")
            }
        }
    }

    private var deleteSection: some View {
        Section {
            Button(role: .destructive) {
                showingDeleteConfirm = true
            } label: {
                Label("Delete debt", systemImage: "trash")
            }
        }
    }

    private var formatter: CurrencyFormatter {
        CurrencyFormatter(
            currencyCode: Locale.current.currency?.identifier ?? "USD",
            locale: .current
        )
    }
}
