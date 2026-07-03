//
//  TransactionFormView.swift
//  Lana
//
//  The "new transaction" sheet — the most-used screen in Lana. Used
//  for both create and edit by passing the appropriate `Mode` to the
//  view model.
//
//  Layout (top → bottom):
//   1. Type segmented control (Expense / Income / Transfer).
//   2. Big amount display + currency code.
//   3. Custom calculator-style keypad.
//   4. Horizontal category chip strip (hidden for transfers).
//   5. Account row (and destination row for transfers).
//   6. Date row.
//   7. Notes row.
//
//  Save button is the only primary action. Tapping outside the keypad
//  rows is fine — there are no system text fields stealing focus
//  except the notes editor, which uses a sheet so it doesn't compete
//  with the keypad layout.
//

import PhotosUI
import SwiftUI

struct TransactionFormView: View {
    @Environment(\.repositories) private var repositories
    @Environment(\.dismiss) private var dismiss
    @Environment(\.isPremium) private var isPremium
    @Environment(\.streakService) private var streakService

    @State private var viewModel: TransactionFormViewModel
    @State private var showingNotesEditor: Bool = false
    @State private var showingDeleteConfirm: Bool = false
    @State private var showingPhotoPicker: Bool = false
    @State private var showingCamera: Bool = false
    @State private var showingPaywall: Bool = false
    @State private var selectedPhotoItem: PhotosPickerItem?

    init(mode: TransactionFormViewModel.Mode = .create, repositories: LanaRepositories) {
        _viewModel = State(
            initialValue: TransactionFormViewModel(mode: mode, repositories: repositories)
        )
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: LanaSpacing.lg) {
                    typeSegment
                    amountDisplay
                    AmountKeypad(buffer: $viewModel.amountBuffer)
                    if isPremium {
                        receiptScanRow
                    }
                    if viewModel.type != .transfer {
                        if let suggestion = viewModel.aiSuggestion {
                            aiSuggestionBanner(suggestion)
                        }
                        categoryStrip
                    }
                    detailsCard
                }
                .padding(.horizontal, LanaSpacing.lg)
                .padding(.bottom, LanaSpacing.xl)
            }
            .background(Color.lanaBackground)
            .navigationTitle(navigationTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { toolbarContent }
            .task {
                viewModel.streakService = streakService
                await viewModel.load()
            }
            .sheet(isPresented: $showingNotesEditor) {
                NotesEditorSheet(notes: $viewModel.notes)
            }
            .sheet(isPresented: $showingPaywall) {
                PaywallView()
            }
            .photosPicker(
                isPresented: $showingPhotoPicker,
                selection: $selectedPhotoItem,
                matching: .images
            )
            .onChange(of: selectedPhotoItem) { _, newItem in
                guard let newItem else { return }
                Task {
                    if let data = try? await newItem.loadTransferable(type: Data.self),
                       let image = UIImage(data: data) {
                        viewModel.receiptImage = image
                        await viewModel.processReceipt()
                    }
                }
            }
            .confirmationDialog(
                "Delete this transaction?",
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

    // MARK: - Subviews

    private var navigationTitle: LocalizedStringKey {
        if case .edit = viewModel.mode { return "Edit transaction" }
        return "New transaction"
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
        if case .edit = viewModel.mode {
            ToolbarItem(placement: .topBarLeading) {
                Button(role: .destructive) {
                    showingDeleteConfirm = true
                } label: {
                    Image(systemName: "trash")
                }
            }
        }
    }

    private var typeSegment: some View {
        Picker(selection: $viewModel.type) {
            Text("Expense").tag(TransactionType.expense)
            Text("Income").tag(TransactionType.income)
            Text("Transfer").tag(TransactionType.transfer)
        } label: {
            Text("Transaction type")
        }
        .labelsHidden()
        .pickerStyle(.segmented)
    }

    private var amountDisplay: some View {
        let displayBuffer = viewModel.amountBuffer.isEmpty ? "0" : viewModel.amountBuffer
        return HStack(alignment: .firstTextBaseline, spacing: LanaSpacing.sm) {
            Text(verbatim: displayBuffer)
                .font(.lanaAmountHero)
                .foregroundStyle(amountColor)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
            Text(verbatim: amountCurrencyCode)
                .font(.lanaSubheadline)
                .foregroundStyle(Color.lanaSecondaryText)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, LanaSpacing.lg)
    }

    private var amountColor: Color {
        switch viewModel.type {
        case .income: .lanaIncome
        case .expense: .lanaExpense
        case .transfer: .lanaPrimaryText
        }
    }

    private var amountCurrencyCode: String {
        viewModel.accounts
            .first { $0.id == viewModel.selectedAccountID }?
            .currencyCode ?? ""
    }

    private var categoryStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: LanaSpacing.md) {
                ForEach(viewModel.categoriesForSelectedType, id: \.id) { category in
                    categoryChip(category)
                }
            }
            .padding(.horizontal, LanaSpacing.xs)
        }
    }

    private func categoryChip(_ category: Category) -> some View {
        let isSelected = viewModel.selectedCategoryID == category.id
        return Button {
            HapticManager.shared.impact(.light)
            viewModel.selectedCategoryID = category.id
        } label: {
            VStack(spacing: LanaSpacing.xs) {
                CategoryIcon(
                    symbol: category.iconSymbol,
                    tint: Color.lanaHex(category.colorHex),
                    size: .medium
                )
                .overlay {
                    Circle()
                        .strokeBorder(
                            Color.lanaAccent,
                            lineWidth: isSelected ? LanaStroke.thick : 0
                        )
                }
                Text(verbatim: category.name)
                    .font(.lanaCaption)
                    .foregroundStyle(
                        isSelected ? Color.lanaPrimaryText : Color.lanaSecondaryText
                    )
                    .lineLimit(1)
            }
            .frame(width: 72)
        }
        .buttonStyle(.plain)
    }

    private var detailsCard: some View {
        VStack(spacing: 0) {
            accountRow

            if viewModel.type == .transfer {
                Divider().padding(.leading, LanaSpacing.lg)
                destinationRow
            }

            Divider().padding(.leading, LanaSpacing.lg)
            dateRow

            Divider().padding(.leading, LanaSpacing.lg)
            notesRow
        }
        .background {
            RoundedRectangle(cornerRadius: LanaRadius.card, style: .continuous)
                .fill(Color.lanaSecondaryBackground)
        }
    }

    private var accountRow: some View {
        accountPickerRow(
            label: viewModel.type == .transfer ? "From" : "Account",
            selection: $viewModel.selectedAccountID
        )
    }

    private var destinationRow: some View {
        accountPickerRow(label: "To", selection: $viewModel.transferDestinationID)
    }

    private func accountPickerRow(
        label: LocalizedStringKey,
        selection: Binding<UUID?>
    ) -> some View {
        let selected = viewModel.accounts.first { $0.id == selection.wrappedValue }
        return Menu {
            ForEach(viewModel.accounts, id: \.id) { account in
                Button {
                    selection.wrappedValue = account.id
                } label: {
                    Text(verbatim: account.name)
                    if account.id == selection.wrappedValue {
                        Image(systemName: "checkmark")
                    }
                }
            }
        } label: {
            HStack {
                Text(label)
                    .font(.lanaBody)
                    .foregroundStyle(Color.lanaPrimaryText)
                Spacer()
                Text(verbatim: selected?.name ?? String(localized: "Select"))
                    .font(.lanaBody)
                    .foregroundStyle(Color.lanaSecondaryText)
                Image(systemName: "chevron.up.chevron.down")
                    .font(.caption)
                    .foregroundStyle(Color.lanaTertiaryText)
            }
            .padding(LanaSpacing.lg)
            .frame(minHeight: LanaSize.minTouchTarget)
            .contentShape(Rectangle())
        }
    }

    private var dateRow: some View {
        HStack {
            Text("Date")
                .font(.lanaBody)
                .foregroundStyle(Color.lanaPrimaryText)
            Spacer()
            DatePicker(
                "",
                selection: $viewModel.date,
                displayedComponents: [.date, .hourAndMinute]
            )
            .labelsHidden()
        }
        .padding(LanaSpacing.lg)
        .frame(minHeight: LanaSize.minTouchTarget)
    }

    private var notesRow: some View {
        Button {
            showingNotesEditor = true
        } label: {
            HStack {
                Text("Notes")
                    .font(.lanaBody)
                    .foregroundStyle(Color.lanaPrimaryText)
                Spacer()
                Text(verbatim: viewModel.notes.isEmpty
                    ? String(localized: "Add note")
                    : viewModel.notes)
                    .font(.lanaBody)
                    .foregroundStyle(Color.lanaSecondaryText)
                    .lineLimit(1)
                    .truncationMode(.tail)
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundStyle(Color.lanaTertiaryText)
            }
            .padding(LanaSpacing.lg)
            .frame(minHeight: LanaSize.minTouchTarget)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    // MARK: - Receipt scan (Premium)

    private var receiptScanRow: some View {
        HStack(spacing: LanaSpacing.md) {
            Button {
                showingPhotoPicker = true
            } label: {
                Label {
                    if viewModel.isProcessingOCR {
                        HStack(spacing: LanaSpacing.sm) {
                            ProgressView().controlSize(.small)
                            Text("Scanning receipt...")
                        }
                    } else {
                        Text("Scan receipt")
                    }
                } icon: {
                    Image(systemName: "doc.text.viewfinder")
                }
                .font(.lanaSubheadline)
                .foregroundStyle(Color.lanaAccent)
            }
            .disabled(viewModel.isProcessingOCR)

            Spacer()

            if viewModel.receiptImage != nil && !viewModel.isProcessingOCR {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(Color.lanaSuccess)
            }
        }
        .padding(.horizontal, LanaSpacing.xs)
    }

    private func aiSuggestionBanner(_ suggestion: String) -> some View {
        HStack(spacing: LanaSpacing.sm) {
            Image(systemName: "brain.fill")
                .font(.caption)
                .foregroundStyle(Color.lanaAccent)
            Text("AI suggests: \(suggestion)")
                .font(.lanaCaption)
                .foregroundStyle(Color.lanaSecondaryText)
            Spacer()
            Button {
                if let match = viewModel.categoriesForSelectedType.first(where: {
                    $0.name.lowercased() == suggestion.lowercased()
                }) {
                    HapticManager.shared.impact(.light)
                    viewModel.selectedCategoryID = match.id
                }
            } label: {
                Text("Apply")
                    .font(.lanaCaptionEmphasis)
                    .foregroundStyle(Color.lanaAccent)
            }
        }
        .padding(.horizontal, LanaSpacing.md)
        .padding(.vertical, LanaSpacing.sm)
        .background {
            RoundedRectangle(cornerRadius: LanaRadius.sm, style: .continuous)
                .fill(Color.lanaAccent.opacity(LanaOpacity.subtleTint))
        }
    }
}

// MARK: - Notes editor sheet
//
// Pulled out so the keypad layout never has to compete with the
// system keyboard. The user taps "Notes", types in a dedicated
// sheet, then dismisses back to the form.

private struct NotesEditorSheet: View {
    @Binding var notes: String
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            TextEditor(text: $notes)
                .font(.lanaBody)
                .padding(LanaSpacing.lg)
                .navigationTitle("Notes")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") { dismiss() }
                    }
                }
        }
    }
}
