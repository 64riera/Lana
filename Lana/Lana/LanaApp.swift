//
//  LanaApp.swift
//  Lana
//
//  Created by Sergio Rivera on 06/04/26.
//

import SwiftData
import SwiftUI

@main
struct LanaApp: App {
    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            Item.self,
        ])
        let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)

        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            #if DEBUG
            // In DEBUG we wrap the app in a TabView with the design
            // system gallery as the second tab. RELEASE compiles
            // straight to `ContentView`, no overhead, no extra symbols.
            TabView {
                Tab("App", systemImage: "app.fill") {
                    ContentView()
                }
                Tab("DS", systemImage: "paintpalette.fill") {
                    ComponentGallery()
                }
            }
            .tint(Color.lanaAccent)
            #else
            ContentView()
                .tint(Color.lanaAccent)
            #endif
        }
        .modelContainer(sharedModelContainer)
    }
}
