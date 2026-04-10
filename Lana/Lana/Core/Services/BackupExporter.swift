//
//  BackupExporter.swift
//  Lana
//
//  Exports all user data as an AES-256-GCM encrypted JSON file.
//  The password is user-provided. The resulting file can be shared
//  via the standard iOS share sheet.
//
//  Data flow: repositories → CodableBackup → JSON → encrypt → file.
//  Restoration is a future phase; for now the export provides a
//  safety net.
//

import CryptoKit
import Foundation
import OSLog

enum BackupExporter {
    // MARK: - Codable snapshot

    struct Backup: Codable {
        let version: Int = 1
        let exportedAt: Date
        let accounts: [AccountSnapshot]
        let categories: [CategorySnapshot]
        let transactions: [TransactionSnapshot]
        let budgets: [BudgetSnapshot]
        let goals: [GoalSnapshot]
        let debts: [DebtSnapshot]
    }

    struct AccountSnapshot: Codable {
        let id: UUID
        let name: String
        let type: String
        let currencyCode: String
        let initialBalance: Decimal
        let iconSymbol: String
        let colorHex: String
        let isArchived: Bool
        let includeInTotals: Bool
        let creditLimit: Decimal
        let statementCutoffDay: Int
        let paymentDueDay: Int
    }

    struct CategorySnapshot: Codable {
        let id: UUID
        let name: String
        let type: String
        let iconSymbol: String
        let colorHex: String
    }

    struct TransactionSnapshot: Codable {
        let id: UUID
        let amount: Decimal
        let date: Date
        let type: String
        let notes: String
        let accountID: UUID?
        let categoryID: UUID?
        let transferDestinationID: UUID?
    }

    struct BudgetSnapshot: Codable {
        let id: UUID
        let amount: Decimal
        let period: String
        let categoryID: UUID?
        let notes: String
    }

    struct GoalSnapshot: Codable {
        let id: UUID
        let name: String
        let targetAmount: Decimal
        let currentAmount: Decimal
        let status: String
        let iconSymbol: String
        let colorHex: String
    }

    struct DebtSnapshot: Codable {
        let id: UUID
        let name: String
        let principal: Decimal
        let currentBalance: Decimal
        let annualInterestRate: Decimal
        let minimumPayment: Decimal
        let strategy: String
    }

    // MARK: - Export

    private static let logger = Logger(subsystem: "sergio.Lana", category: "backup")

    /// Builds a full snapshot from the repositories, encrypts it, and
    /// writes to a temp file. Returns the file URL for sharing.
    @MainActor
    static func export(
        repositories: LanaRepositories,
        password: String
    ) async throws -> URL {
        let backup = try await buildBackup(repositories: repositories)
        let json = try JSONEncoder.lanaBackup.encode(backup)
        let encrypted = try encrypt(data: json, password: password)

        let fileName = "lana-backup-\(dateString()).lanabackup"
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)
        try encrypted.write(to: url)
        return url
    }

    // MARK: - Build snapshot

    @MainActor
    private static func buildBackup(repositories: LanaRepositories) async throws -> Backup {
        let accounts = try await repositories.account.fetchAll()
        let categories = try await repositories.category.fetchAll()
        let transactions = try await repositories.transaction.fetchAll()
        let budgets = try await repositories.budget.fetchAll()
        let goals = try await repositories.goal.fetchAll()
        let debts = try await repositories.debt.fetchAll()

        return Backup(
            exportedAt: Date(),
            accounts: accounts.map { a in
                AccountSnapshot(
                    id: a.id, name: a.name, type: a.type.rawValue,
                    currencyCode: a.currencyCode, initialBalance: a.initialBalance,
                    iconSymbol: a.iconSymbol, colorHex: a.colorHex,
                    isArchived: a.isArchived, includeInTotals: a.includeInTotals,
                    creditLimit: a.creditLimit,
                    statementCutoffDay: a.statementCutoffDay,
                    paymentDueDay: a.paymentDueDay
                )
            },
            categories: categories.map { c in
                CategorySnapshot(
                    id: c.id, name: c.name, type: c.type.rawValue,
                    iconSymbol: c.iconSymbol, colorHex: c.colorHex
                )
            },
            transactions: transactions.map { t in
                TransactionSnapshot(
                    id: t.id, amount: t.amount, date: t.date,
                    type: t.type.rawValue, notes: t.notes,
                    accountID: t.account?.id,
                    categoryID: t.category?.id,
                    transferDestinationID: t.transferDestination?.id
                )
            },
            budgets: budgets.map { b in
                BudgetSnapshot(
                    id: b.id, amount: b.amount, period: b.period.rawValue,
                    categoryID: b.category?.id, notes: b.notes
                )
            },
            goals: goals.map { g in
                GoalSnapshot(
                    id: g.id, name: g.name,
                    targetAmount: g.targetAmount,
                    currentAmount: g.currentAmount,
                    status: g.status.rawValue,
                    iconSymbol: g.iconSymbol,
                    colorHex: g.colorHex
                )
            },
            debts: debts.map { d in
                DebtSnapshot(
                    id: d.id, name: d.name,
                    principal: d.principal,
                    currentBalance: d.currentBalance,
                    annualInterestRate: d.annualInterestRate,
                    minimumPayment: d.minimumPayment,
                    strategy: d.strategy.rawValue
                )
            }
        )
    }

    // MARK: - Encryption (AES-256-GCM)

    private static func encrypt(data: Data, password: String) throws -> Data {
        let salt = generateSalt()
        let key = deriveKey(password: password, salt: salt)
        let sealedBox = try AES.GCM.seal(data, using: key)
        guard let combined = sealedBox.combined else {
            throw ExportError.encryptionFailed
        }
        // File format: 16-byte salt + sealed box (nonce + ciphertext + tag).
        return salt + combined
    }

    private static func deriveKey(password: String, salt: Data) -> SymmetricKey {
        // PBKDF2 is not available in CryptoKit; use HKDF with
        // SHA256(password+salt) as input key material. Good enough for
        // a local backup file.
        let passwordData = Data(password.utf8)
        let ikm = SHA256.hash(data: passwordData + salt)
        return HKDF<SHA256>.deriveKey(
            inputKeyMaterial: SymmetricKey(data: ikm),
            salt: salt,
            outputByteCount: 32
        )
    }

    private static func generateSalt() -> Data {
        var bytes = [UInt8](repeating: 0, count: 16)
        _ = SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes)
        return Data(bytes)
    }

    private static func dateString() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: Date())
    }

    enum ExportError: LocalizedError {
        case encryptionFailed

        var errorDescription: String? {
            String(localized: "Failed to encrypt backup data.")
        }
    }
}

private extension JSONEncoder {
    static let lanaBackup: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.sortedKeys]
        return encoder
    }()
}
