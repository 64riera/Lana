//
//  Telemetry.swift
//  Lana
//
//  Telemetry layer placeholder.
//
//  This file groups `TelemetryClient` and `CrashReporter` together on
//  purpose: both protocols belong to the same observability concern
//  and they evolve together (when we wire a real SDK we will swap
//  both no-ops at the same call site in `LanaApp`). File-level SRP is
//  "one reason to change" — these change together — so they share a
//  file. Each protocol is independently narrow (ISP).
//
//  Per the master plan:
//   - Analytics: TelemetryDeck or PostHog (privacy-friendly).
//   - Crash reporting: Sentry.
//
//  This file only defines the *interfaces* and a no-op implementation.
//  When we are ready to wire real SDKs:
//   1. Add the corresponding SPM packages from Xcode.
//   2. Create `TelemetryDeckClient` / `SentryClient` types implementing
//      `TelemetryClient` and `CrashReporter`.
//   3. Inject them in `LanaApp` replacing `NoopTelemetryClient` and
//      `NoopCrashReporter`.
//
//  Coding the app against protocols (instead of concrete SDKs) lets us
//  mock telemetry in tests and disable it in debug.
//

import Foundation
import OSLog

// MARK: - Analytics

protocol TelemetryClient: Sendable {
    func track(_ event: String, properties: [String: String])
    func identify(userID: String)
}

extension TelemetryClient {
    func track(_ event: String) {
        track(event, properties: [:])
    }
}

struct NoopTelemetryClient: TelemetryClient {
    private let logger = Logger(subsystem: "sergio.Lana", category: "telemetry")

    func track(_ event: String, properties: [String: String]) {
        logger.debug("track \(event, privacy: .public) props=\(properties, privacy: .public)")
    }

    func identify(userID: String) {
        logger.debug("identify \(userID, privacy: .private)")
    }
}

// MARK: - Crash reporting

protocol CrashReporter: Sendable {
    func record(_ error: Error, context: [String: String])
}

extension CrashReporter {
    func record(_ error: Error) {
        record(error, context: [:])
    }
}

struct NoopCrashReporter: CrashReporter {
    private let logger = Logger(subsystem: "sergio.Lana", category: "crash")

    func record(_ error: Error, context: [String: String]) {
        logger.error("\(String(describing: error), privacy: .public) ctx=\(context, privacy: .public)")
    }
}
