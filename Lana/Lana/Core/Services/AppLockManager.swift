//
//  AppLockManager.swift
//  Lana
//
//  Manages biometric lock state: Face ID / Touch ID authentication,
//  auto-lock after a configurable background timeout, and the "hide
//  amounts" privacy mode. Settings are persisted in UserDefaults.
//
//  Used by `LanaApp` to observe `scenePhase` and by `RootView` to
//  gate access to the main interface. The `hideAmounts` flag is
//  propagated through the SwiftUI environment so any view that
//  displays money can redact it.
//

import Foundation
import LocalAuthentication
import OSLog
import SwiftUI

@MainActor
@Observable
final class AppLockManager {
    // MARK: - Storage keys

    enum StorageKey {
        static let isAppLockEnabled = "lana_isAppLockEnabled"
        static let autoLockMinutes = "lana_autoLockMinutes"
        static let hideAmounts = "lana_hideAmounts"
    }

    // MARK: - State

    /// Whether the app is currently locked. Set to `true` on cold
    /// launch if biometric lock is enabled, or after the auto-lock
    /// timeout fires.
    var isLocked: Bool = false

    /// Quick toggle that hides all monetary amounts (replaces digits
    /// with `•`). Independent of the biometric lock — a user may want
    /// to hide amounts without locking.
    var hideAmounts: Bool {
        get { UserDefaults.standard.bool(forKey: StorageKey.hideAmounts) }
        set { UserDefaults.standard.set(newValue, forKey: StorageKey.hideAmounts) }
    }

    var isAppLockEnabled: Bool {
        get { UserDefaults.standard.bool(forKey: StorageKey.isAppLockEnabled) }
        set {
            UserDefaults.standard.set(newValue, forKey: StorageKey.isAppLockEnabled)
            if !newValue { isLocked = false }
        }
    }

    /// Minutes before the app auto-locks after going to background.
    /// 0 means lock immediately on background.
    var autoLockMinutes: Int {
        get { UserDefaults.standard.integer(forKey: StorageKey.autoLockMinutes) }
        set { UserDefaults.standard.set(newValue, forKey: StorageKey.autoLockMinutes) }
    }

    /// Whether biometric authentication is available on this device.
    var isBiometricAvailable: Bool {
        let context = LAContext()
        return context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil)
    }

    /// Human-readable biometric type for the UI.
    var biometricTypeName: String {
        let context = LAContext()
        _ = context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil)
        switch context.biometryType {
        case .faceID: return "Face ID"
        case .touchID: return "Touch ID"
        case .opticID: return "Optic ID"
        @unknown default: return "Biometrics"
        }
    }

    private var backgroundDate: Date?
    private let logger = Logger(subsystem: "sergio.Lana", category: "appLock")

    // MARK: - Lifecycle

    init() {
        // Lock on cold launch if enabled.
        if UserDefaults.standard.bool(forKey: StorageKey.isAppLockEnabled) {
            isLocked = true
        }
    }

    /// Call when the app transitions to the background.
    func handleBackground() {
        backgroundDate = Date()
    }

    /// Call when the app returns to the foreground. If the auto-lock
    /// timeout has elapsed, locks the app.
    func handleForeground() {
        guard isAppLockEnabled, let bg = backgroundDate else { return }
        let elapsed = Date().timeIntervalSince(bg)
        let timeout = TimeInterval(autoLockMinutes * 60)
        if elapsed >= timeout {
            isLocked = true
        }
        backgroundDate = nil
    }

    // MARK: - Authentication

    /// Attempts biometric or device-passcode auth. On success, sets
    /// `isLocked = false`. Falls back to passcode if biometrics fail.
    func authenticate() async {
        let context = LAContext()
        context.localizedFallbackTitle = String(localized: "Use Passcode")

        do {
            let success = try await context.evaluatePolicy(
                .deviceOwnerAuthentication,
                localizedReason: String(localized: "Unlock Lana to access your finances")
            )
            if success { isLocked = false }
        } catch {
            logger.warning("Authentication failed: \(String(reflecting: error), privacy: .public)")
        }
    }
}

// MARK: - Environment

extension EnvironmentValues {
    @Entry var hideAmounts: Bool = false
}
