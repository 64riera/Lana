//
//  PremiumManager.swift
//  Lana
//
//  Manages the user's Premium subscription state via StoreKit 2.
//  Exposes a single `isPremium` flag that every feature reads to
//  decide whether to gate or unlock. Handles purchases, restores,
//  and real-time entitlement updates.
//
//  Product IDs:
//   - sergio.Lana.premium.monthly
//   - sergio.Lana.premium.annual
//   - sergio.Lana.premium.lifetime
//
//  The free trial (7 days) is configured in App Store Connect on
//  the monthly/annual subscriptions. StoreKit 2 handles it
//  automatically — no client-side logic needed.
//

import Foundation
import OSLog
import StoreKit

@MainActor
@Observable
final class PremiumManager {
    // MARK: - Published state

    private(set) var isPremium: Bool = false
    private(set) var products: [Product] = []
    private(set) var purchaseInProgress: Bool = false
    /// Last error message from a purchase or restore attempt.
    /// Set to nil to dismiss the alert.
    var errorMessage: String?

    // MARK: - Product IDs

    enum ProductID {
        static let monthly = "sergio.Lana.premium.monthly"
        static let annual = "sergio.Lana.premium.annual"
        static let lifetime = "sergio.Lana.premium.lifetime"

        static var all: [String] { [monthly, annual, lifetime] }
    }

    private let logger = Logger(subsystem: "sergio.Lana", category: "premium")
    private var updateListenerTask: Task<Void, Never>?

    // MARK: - Lifecycle

    init() {
        updateListenerTask = listenForTransactionUpdates()
    }

    /// Call on launch and whenever the app returns to foreground.
    func loadProducts() async {
        do {
            let storeProducts = try await Product.products(for: ProductID.all)
            products = storeProducts.sorted { $0.price < $1.price }
        } catch {
            logger.error("Failed to load products: \(String(reflecting: error), privacy: .public)")
        }
    }

    /// Checks current entitlements from the App Store receipt.
    /// Also caches the result so `CloudSyncManager.shouldEnableCloudKit`
    /// can read it synchronously at the next app launch.
    func checkEntitlements() async {
        let wasPremium = isPremium
        isPremium = await hasActiveEntitlement()

        // When upgrading to Premium, auto-enable cloud sync so the
        // next app launch creates the container with .automatic.
        if isPremium && !wasPremium {
            UserDefaults.standard.set(true, forKey: "cloudSyncEnabled")
            needsRelaunchForSync = true
        }
    }

    /// Set when the user upgrades to Premium mid-session. The
    /// container must be recreated on the next cold launch to
    /// enable CloudKit mirroring.
    private(set) var needsRelaunchForSync: Bool = false

    // MARK: - Purchase

    func purchase(_ product: Product) async {
        purchaseInProgress = true
        errorMessage = nil
        defer { purchaseInProgress = false }

        do {
            let result = try await product.purchase()
            switch result {
            case let .success(verification):
                let transaction = try checkVerified(verification)
                await transaction.finish()
                await checkEntitlements()
                logger.info("Purchased \(product.id, privacy: .public)")

            case .userCancelled:
                break

            case .pending:
                logger.info("Purchase pending approval for \(product.id, privacy: .public)")

            @unknown default:
                break
            }
        } catch {
            errorMessage = error.localizedDescription
            logger.error("Purchase failed: \(String(reflecting: error), privacy: .public)")
        }
    }

    /// Restores purchases. StoreKit 2 generally handles this automatically
    /// but the user expects a manual restore button per App Store guidelines.
    func restore() async {
        purchaseInProgress = true
        errorMessage = nil
        defer { purchaseInProgress = false }

        do {
            try await AppStore.sync()
            await checkEntitlements()
        } catch {
            errorMessage = error.localizedDescription
            logger.error("Restore failed: \(String(reflecting: error), privacy: .public)")
        }
    }

    // MARK: - Helpers

    /// Sorted products for display: monthly, annual, lifetime.
    var monthlyProduct: Product? {
        products.first { $0.id == ProductID.monthly }
    }

    var annualProduct: Product? {
        products.first { $0.id == ProductID.annual }
    }

    var lifetimeProduct: Product? {
        products.first { $0.id == ProductID.lifetime }
    }

    /// Annual savings percentage compared to monthly.
    var annualSavingsPercent: Int {
        guard let monthly = monthlyProduct,
              let annual = annualProduct else { return 0 }
        let yearlyAtMonthly = monthly.price * 12
        guard yearlyAtMonthly > 0 else { return 0 }
        let savings = (yearlyAtMonthly - annual.price) / yearlyAtMonthly * 100
        return Int(NSDecimalNumber(decimal: savings).doubleValue)
    }

    // MARK: - Private

    private func hasActiveEntitlement() async -> Bool {
        // Fully qualify to avoid collision with Lana's Transaction model.
        for await result in StoreKit.Transaction.currentEntitlements {
            guard let storeTransaction = try? checkVerified(result) else { continue }
            if ProductID.all.contains(storeTransaction.productID) {
                return true
            }
        }
        return false
    }

    private func checkVerified<T>(_ result: VerificationResult<T>) throws -> T {
        switch result {
        case let .verified(value):
            return value
        case let .unverified(_, error):
            throw error
        }
    }

    private nonisolated func listenForTransactionUpdates() -> Task<Void, Never> {
        Task.detached { [weak self] in
            for await result in StoreKit.Transaction.updates {
                guard let self else { return }
                if let storeTransaction = try? Self.extractVerified(result) {
                    await storeTransaction.finish()
                    await self.checkEntitlements()
                }
            }
        }
    }

    /// Nonisolated static helper so the detached task can verify
    /// without crossing the actor boundary.
    private nonisolated static func extractVerified(
        _ result: VerificationResult<StoreKit.Transaction>
    ) throws -> StoreKit.Transaction {
        switch result {
        case let .verified(value): return value
        case let .unverified(_, error): throw error
        }
    }
}
