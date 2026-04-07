//
//  TestSupport.swift
//  LanaTests
//
//  Shared fixtures for repository tests. Every test gets a fresh
//  in-memory `ModelContainer` so test ordering and parallelism cannot
//  cross-contaminate state.
//
//  IMPORTANT — keep the `ModelContainer` alive for the lifetime of
//  the test. SwiftData's `ModelContext` holds a weak reference to
//  its parent container; if the container goes out of scope, every
//  subsequent context operation crashes with no useful error. The
//  helpers below return the container (or hold it inside a returned
//  bundle) so the caller can keep ARC happy.
//

import Foundation
import SwiftData
@testable import Lana

@MainActor
enum TestSupport {
    /// Returns a fresh in-memory `ModelContainer`. Each test gets
    /// its own — never share. Callers grab `.mainContext` off this.
    static func makeContainer() throws -> ModelContainer {
        try ModelContainerFactory.makeInMemoryContainer()
    }

    /// Bundle that pairs a fresh in-memory container with the full
    /// repository graph wired against it. Holding the returned value
    /// for the duration of the test keeps the container alive.
    @MainActor
    struct Fixture {
        let container: ModelContainer
        let repositories: LanaRepositories

        var context: ModelContext { container.mainContext }
    }

    static func makeFixture() throws -> Fixture {
        let container = try ModelContainerFactory.makeInMemoryContainer()
        return Fixture(
            container: container,
            repositories: LanaRepositories(context: container.mainContext)
        )
    }
}
