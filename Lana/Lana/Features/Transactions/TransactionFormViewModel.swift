//
//  TransactionFormViewModel.swift
//  Lana
//
//  Backs the new- and edit-transaction sheets. A single view model
//  serves both modes — the only difference is whether `save()` calls
//  `repositories.transaction.create` or `update`, plus pre-loading
//  the form fields when editing.
//
//  Why one view model instead of two:
//   - The form is large (10+ fields) and the create/edit difference
//     is two branches in `save()`. Splitting into two types would
//     duplicate the form state declarations and the loading logic.
//   - The view code is also identical between modes, so the form
//     view is shared. One view model keeps that contract clean.
//

import Foundation
import OSLog
import UIKit

@MainActor
@Observable
final class TransactionFormViewModel {
    /// Whether this form is creating a new transaction or editing an
    /// existing one. The associated value carries the transaction so
    /// `save()` and `delete()` can target it directly.
    enum Mode {
        case create
        case edit(Transaction)
    }

    // MARK: - Form fields

    var type: TransactionType = .expense {
        didSet {
            // Switching type can invalidate the selected category
            // (income vs expense lists are disjoint). Clear it so the
            // user re-picks rather than carrying a wrong-typed one.
            if oldValue != type { selectedCategoryID = nil }
        }
    }

    var amountBuffer: String = ""
    var date: Date = Date()
    var notes: String = ""
    var selectedCategoryID: UUID?
    var selectedAccountID: UUID?
    var transferDestinationID: UUID?

    // MARK: - AI / OCR state (Premium)

    /// Image captured from camera or photo library for OCR.
    var receiptImage: UIImage?
    private(set) var isProcessingOCR: Bool = false
    private(set) var ocrError: String?
    private(set) var aiSuggestion: String?
    private(set) var isLoadingAISuggestion: Bool = false

    // MARK: - Loaded reference data

    private(set) var allCategories: [Category] = []
    private(set) var allAccounts: [Account] = []

    var categoriesForSelectedType: [Category] {
        let target: CategoryType = type == .income ? .income : .expense
        return allCategories.filter { $0.type == target }
    }

    var accounts: [Account] { allAccounts }

    // MARK: - Derived state

    var amount: Decimal { AmountBuffer.decimal(from: amountBuffer) }

    /// Save is enabled when the form has the minimum viable shape:
    /// a positive amount, an account, and (for non-transfers) a
    /// category, plus a destination account distinct from the source
    /// for transfers.
    var canSave: Bool {
        guard amount > 0 else { return false }
        guard selectedAccountID != nil else { return false }
        switch type {
        case .income, .expense:
            return selectedCategoryID != nil
        case .transfer:
            guard let destination = transferDestinationID,
                  let source = selectedAccountID,
                  destination != source else { return false }
            return true
        }
    }

    private(set) var isSaving: Bool = false
    private(set) var loadError: Error?

    let mode: Mode
    private let repositories: LanaRepositories
    /// Set from the view after init so the environment value is available.
    var streakService: StreakService?
    private let logger = Logger(subsystem: "sergio.Lana", category: "transactionForm")

    init(mode: Mode = .create, repositories: LanaRepositories) {
        self.mode = mode
        self.repositories = repositories
        if case let .edit(transaction) = mode {
            self.type = transaction.type
            self.amountBuffer = AmountBuffer.buffer(from: transaction.amount)
            self.date = transaction.date
            self.notes = transaction.notes
            self.selectedCategoryID = transaction.category?.id
            self.selectedAccountID = transaction.account?.id
            self.transferDestinationID = transaction.transferDestination?.id
        }
    }

    // MARK: - Loading reference data

    /// Pulls the categories + accounts the form needs to render its
    /// pickers. Called from the view's `.task` so loading errors
    /// surface as a state and the SwiftUI lifecycle handles
    /// cancellation on dismiss.
    func load() async {
        do {
            allCategories = try await repositories.category.fetchAll()
            allAccounts = try await repositories.account.fetchActive()

            // Auto-pick the first account on create, mirroring the
            // user's most common case (one cash account from
            // onboarding). Edit mode already has this set from
            // `init`.
            if case .create = mode, selectedAccountID == nil {
                selectedAccountID = allAccounts.first?.id
            }
        } catch {
            loadError = error
            logger.error("Failed to load form references: \(String(reflecting: error), privacy: .public)")
        }
    }

    // MARK: - Save / delete

    /// Persists the form. Returns `true` on success so the view can
    /// dismiss; returns `false` (and logs) on failure so the user
    /// stays on the sheet and can retry.
    @discardableResult
    func save() async -> Bool {
        guard canSave, !isSaving else { return false }
        isSaving = true
        defer { isSaving = false }

        let category = allCategories.first { $0.id == selectedCategoryID }
        let account = allAccounts.first { $0.id == selectedAccountID }
        let destination = allAccounts.first { $0.id == transferDestinationID }

        do {
            switch mode {
            case .create:
                let transaction = Transaction(
                    amount: amount,
                    date: date,
                    type: type,
                    notes: notes,
                    account: account,
                    category: type == .transfer ? nil : category,
                    transferDestination: type == .transfer ? destination : nil
                )
                try await repositories.transaction.create(transaction)
            case let .edit(transaction):
                transaction.amount = amount
                transaction.date = date
                transaction.type = type
                transaction.notes = notes
                transaction.account = account
                transaction.category = type == .transfer ? nil : category
                transaction.transferDestination = type == .transfer ? destination : nil
                try await repositories.transaction.update(transaction)
            }
            streakService?.recordActivity(on: date)
            return true
        } catch {
            logger.error("Failed to save transaction: \(String(reflecting: error), privacy: .public)")
            return false
        }
    }

    /// Deletes the edited transaction. No-op in create mode.
    @discardableResult
    func delete() async -> Bool {
        guard case let .edit(transaction) = mode else { return false }
        do {
            try await repositories.transaction.delete(transaction)
            return true
        } catch {
            logger.error("Failed to delete transaction: \(String(reflecting: error), privacy: .public)")
            return false
        }
    }

    // MARK: - Receipt OCR (Premium)

    /// Runs Vision OCR on the receipt image and pre-fills the form
    /// with extracted data (amount, date, merchant → notes).
    func processReceipt() async {
        guard let image = receiptImage else { return }
        isProcessingOCR = true
        ocrError = nil
        defer { isProcessingOCR = false }

        do {
            let data = try await ReceiptOCRService.scan(image: image)
            if let amount = data.amount {
                amountBuffer = AmountBuffer.buffer(from: amount)
            }
            if let date = data.date {
                self.date = date
            }
            if let merchant = data.merchant {
                notes = merchant
            }
            // If we got a merchant, try AI categorization.
            if data.merchant != nil || !notes.isEmpty {
                await suggestCategory()
            }
        } catch {
            ocrError = error.localizedDescription
            logger.error("OCR failed: \(String(reflecting: error), privacy: .public)")
        }
    }

    // MARK: - AI category suggestion (Premium)

    /// Asks Claude to suggest a category based on the notes/merchant.
    func suggestCategory() async {
        let description = notes
        guard !description.isEmpty else { return }
        let categoryNames = categoriesForSelectedType.map(\.name)
        guard !categoryNames.isEmpty else { return }

        isLoadingAISuggestion = true
        aiSuggestion = nil
        defer { isLoadingAISuggestion = false }

        do {
            let suggestion = try await AICategorizationService.suggestCategory(
                description: description,
                merchant: nil,
                availableCategories: categoryNames
            )
            if let suggestion, suggestion.confidence > 0.3 {
                aiSuggestion = suggestion.categoryName
                // Auto-select if confidence is high.
                if suggestion.confidence > 0.7 {
                    if let match = categoriesForSelectedType.first(where: {
                        $0.name.lowercased() == suggestion.categoryName.lowercased()
                    }) {
                        selectedCategoryID = match.id
                    }
                }
            }
        } catch {
            logger.info("AI suggestion failed (non-fatal): \(String(reflecting: error), privacy: .public)")
        }
    }
}
