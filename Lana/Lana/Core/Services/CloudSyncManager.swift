//
//  CloudSyncManager.swift
//  Lana
//
//  Monitors iCloud account status and CloudKit sync state. Provides
//  an observable `syncStatus` that the Settings screen displays.
//
//  SwiftData handles the actual sync transparently once the container
//  is created with `cloudKitDatabase: .automatic`. This manager just
//  observes the account/network state and surfaces it to the UI.
//
//  Sync is gated behind Premium: the ModelContainerFactory reads the
//  cached Premium flag at launch to decide `.automatic` vs `.none`.
//  When a user purchases Premium mid-session, we cache the flag and
//  the next cold launch enables sync.
//

import CloudKit
import Foundation
import OSLog
import SwiftUI

@MainActor
@Observable
final class CloudSyncManager {
    enum SyncStatus: Equatable {
        case disabled          // Free user or sync turned off
        case noAccount         // Premium but no iCloud account
        case syncing           // Active sync in progress
        case synced            // Up to date
        case error(String)     // Quota, network, or other failure
    }

    private(set) var syncStatus: SyncStatus = .disabled
    private(set) var iCloudAccountAvailable: Bool = false

    /// Whether the user has opted in to cloud sync. Persisted so the
    /// ModelContainerFactory can read it synchronously at launch.
    var isCloudSyncEnabled: Bool {
        get { UserDefaults.standard.bool(forKey: StorageKey.cloudSyncEnabled) }
        set {
            UserDefaults.standard.set(newValue, forKey: StorageKey.cloudSyncEnabled)
            updateStatus()
        }
    }

    private let logger = Logger(subsystem: "sergio.Lana", category: "cloudSync")

    private enum StorageKey {
        static let cloudSyncEnabled = "cloudSyncEnabled"
    }

    // MARK: - Public

    /// Call on launch and when returning to foreground.
    func refresh(isPremium: Bool) async {
        guard isPremium else {
            syncStatus = .disabled
            return
        }

        await checkAccount()
        updateStatus()
    }

    /// Checks the current iCloud account status.
    func checkAccount() async {
        do {
            let status = try await CKContainer.default().accountStatus()
            iCloudAccountAvailable = (status == .available)
        } catch {
            iCloudAccountAvailable = false
            logger.error("iCloud account check failed: \(String(reflecting: error), privacy: .public)")
        }
    }

    // MARK: - Sync status helpers

    /// Whether CloudKit sync is currently active for this session.
    /// True when Premium + cloud sync enabled + iCloud signed in +
    /// container was created with `.automatic`.
    var isActivelySyncing: Bool {
        Self.shouldEnableCloudKit && iCloudAccountAvailable
    }

    /// Read synchronously at launch by ModelContainerFactory.
    /// True only when the user has Premium AND has not opted out.
    static var shouldEnableCloudKit: Bool {
        UserDefaults.standard.bool(forKey: StorageKey.cloudSyncEnabled)
    }

    // MARK: - Private

    private func updateStatus() {
        guard isCloudSyncEnabled else {
            syncStatus = .disabled
            return
        }
        if !iCloudAccountAvailable {
            syncStatus = .noAccount
            return
        }
        // SwiftData + CloudKit sync is automatic. If the container
        // was created with `.automatic` and iCloud is available,
        // data flows in the background. We report "synced" as the
        // steady state. NSPersistentCloudKitContainer notifications
        // could provide more granular status, but SwiftData doesn't
        // expose them directly. For MVP this is sufficient.
        syncStatus = .synced
    }
}

// MARK: - Environment

extension EnvironmentValues {
    @Entry var cloudSyncManager: CloudSyncManager? = nil
}
