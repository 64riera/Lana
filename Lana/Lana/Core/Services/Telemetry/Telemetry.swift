//
//  Telemetry.swift
//  Lana
//
//  Placeholder de la capa de telemetría.
//
//  En el plan maestro:
//   - Analytics: TelemetryDeck o PostHog (privacy-friendly).
//   - Crash reporting: Sentry.
//
//  Aquí solo se define la *interfaz* y una implementación no-op.
//  Cuando estemos listos para conectar SDKs reales:
//   1. Agregar los packages SPM correspondientes desde Xcode.
//   2. Crear `TelemetryDeckClient` / `SentryClient` que implementen
//      `TelemetryClient` y `CrashReporter`.
//   3. Inyectarlos en `LanaApp` reemplazando los `NoopTelemetryClient`
//      y `NoopCrashReporter`.
//
//  Mantener la app contra protocolos (no contra SDKs concretos) nos
//  permite mockear en tests y desactivar telemetría en debug.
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
