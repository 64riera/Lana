//
//  ModelContainerFactory.swift
//  Lana
//
//  Single source of truth for the SwiftData schema and the
//  `ModelContainer` instances Lana uses at runtime and in tests.
//
//  Centralizing this here means:
//   - Adding a new `@Model` class is a one-line change in `schema`
//     and the rest of the app picks it up automatically.
//   - Tests get an in-memory container via the same factory, so the
//     schema under test always matches production.
//
//  CloudKit (Fase 15):
//   When the user is Premium and has opted in to cloud sync,
//   `CloudSyncManager.shouldEnableCloudKit` returns true and the
//   container is created with `cloudKitDatabase: .automatic`.
//   SwiftData then mirrors every local write to the user's private
//   CloudKit database transparently — no repository changes needed.
//   Existing local data is uploaded on the first sync.
//
//  Development resilience:
//   In DEBUG, if the container fails to open (which happens whenever
//   models change in a way that requires a SwiftData migration we
//   have not yet written), we wipe the local store and try again.
//   This is destructive but appropriate for a project that is still
//   pre-1.0 — the alternative is hand-writing migrations for every
//   schema iteration during early development.
//

import Foundation
import OSLog
import SwiftData

enum ModelContainerFactory {
    /// Every `@Model` class Lana persists. Order does not matter for
    /// SwiftData, but listing them here makes the surface explicit
    /// and catches "forgot to register a model" bugs at compile time.
    static let schema = Schema([
        Account.self,
        Category.self,
        Transaction.self,
        RecurringTransaction.self,
        Budget.self,
        Goal.self,
        Debt.self,
        CurrencyRate.self,
        Streak.self,
    ])

    /// Production container, persisted on disk in the app's Application
    /// Support directory under a Lana-owned filename. We control the
    /// URL explicitly so the dev-only "wipe on failure" recovery has
    /// a known target.
    ///
    /// CloudKit mirroring is enabled when the user is Premium and has
    /// opted in (`CloudSyncManager.shouldEnableCloudKit`). When off,
    /// the container stays local-only and the simulator / signed-out
    /// iCloud users do not hit CKAccountStatusNoAccount failures.
    @MainActor
    static func makeProductionContainer() -> ModelContainer {
        let storeURL = defaultStoreURL()
        let cloudDB: ModelConfiguration.CloudKitDatabase =
            CloudSyncManager.shouldEnableCloudKit ? .automatic : .none
        let configuration = ModelConfiguration(
            schema: schema,
            url: storeURL,
            cloudKitDatabase: cloudDB
        )

        do {
            return try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            #if DEBUG
            let logger = Logger(subsystem: "sergio.Lana", category: "container")
            logger.error(
                "ModelContainer first attempt failed: \(String(reflecting: error), privacy: .public). Wiping store and retrying."
            )
            wipeStore(at: storeURL)
            do {
                return try ModelContainer(for: schema, configurations: [configuration])
            } catch {
                fatalError("ModelContainer creation failed even after wipe: \(String(reflecting: error))")
            }
            #else
            fatalError("Could not create production ModelContainer: \(error)")
            #endif
        }
    }

    /// In-memory container for unit tests and SwiftUI previews.
    /// Throws so tests can fail cleanly instead of crashing the host.
    ///
    /// `cloudKitDatabase: .none` is required here as well — the test
    /// bundle inherits the host app's CloudKit entitlements, and
    /// without opting out SwiftData tries to initialize CloudKit
    /// mirroring inside the simulator where there is no signed-in
    /// iCloud account, which crashes on first insert.
    @MainActor
    static func makeInMemoryContainer() throws -> ModelContainer {
        let configuration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: true,
            cloudKitDatabase: .none
        )
        return try ModelContainer(
            for: schema,
            configurations: [configuration]
        )
    }

    // MARK: - Private store URL helpers

    private static func defaultStoreURL() -> URL {
        let fileManager = FileManager.default
        let appSupport = (try? fileManager.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )) ?? URL.temporaryDirectory
        return appSupport.appending(path: "Lana.store")
    }

    private static func wipeStore(at url: URL) {
        let fileManager = FileManager.default
        // SwiftData uses SQLite under the hood, which writes the
        // main `.store` file plus `-shm` and `-wal` sidecars in WAL
        // journal mode. All three must go for a clean slate.
        let companions = [
            url,
            url.appendingPathExtension("shm"),
            url.appendingPathExtension("wal"),
        ]
        for path in companions {
            try? fileManager.removeItem(at: path)
        }
    }
}
