//
//  LanaApp.swift
//  Lana
//
//  Created by Sergio Rivera on 06/04/26.
//
//  App entry point and composition root. This is the only place that
//  knows how to wire concrete repository implementations to their
//  protocols. Every feature reads the repositories from the
//  environment, never instantiating SwiftData primitives directly.
//

import OSLog
import SwiftData
import SwiftUI

@main
struct LanaApp: App {
    /// SwiftData container that backs every persistent model.
    /// Schema and configuration live in `ModelContainerFactory`.
    let modelContainer: ModelContainer

    /// Bag of repositories propagated through the environment.
    let repositories: LanaRepositories

    /// Manages biometric lock, auto-lock timeout, and hide amounts.
    @State private var lockManager = AppLockManager()

    @Environment(\.scenePhase) private var scenePhase

    init() {
        let container = ModelContainerFactory.makeProductionContainer()
        Self.runSeederIfNeeded(in: container)
        self.modelContainer = container
        self.repositories = LanaRepositories(context: container.mainContext)
    }

    var body: some Scene {
        WindowGroup {
            #if DEBUG
            // In DEBUG we wrap the app in a TabView with the design
            // system gallery as the second tab. RELEASE compiles
            // straight to `RootView`, no overhead, no extra symbols.
            TabView {
                Tab("App", systemImage: "app.fill") {
                    RootView(lockManager: lockManager)
                }
                Tab("DS", systemImage: "paintpalette.fill") {
                    ComponentGallery()
                }
            }
            .tint(Color.lanaAccent)
            #else
            RootView(lockManager: lockManager)
                .tint(Color.lanaAccent)
            #endif
        }
        .modelContainer(modelContainer)
        .environment(\.repositories, repositories)
        .onChange(of: scenePhase) { _, newPhase in
            switch newPhase {
            case .background:
                lockManager.handleBackground()
            case .active:
                lockManager.handleForeground()
            default:
                break
            }
        }
    }

    // MARK: - First-launch seeding

    /// Idempotent. Logs and continues on failure — seeding is
    /// best-effort and the app is still usable without it.
    private static func runSeederIfNeeded(in container: ModelContainer) {
        let logger = Logger(subsystem: "sergio.Lana", category: "seeder")
        do {
            let seeder = LanaSeeder(context: container.mainContext)
            try seeder.seedIfNeeded()
        } catch {
            logger.error("Seeding failed: \(String(describing: error), privacy: .public)")
        }
    }
}
