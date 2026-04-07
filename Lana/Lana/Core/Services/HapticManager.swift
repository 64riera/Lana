//
//  HapticManager.swift
//  Lana
//
//  Centralized haptic feedback wrapper. The whole app should go through
//  this type so it is trivial to silence haptics in the future
//  (settings: "vibrations off", low power mode, etc.).
//
//  Pattern: @MainActor singleton. UIKit feedback generators must live on
//  the main thread, so the entire class is isolated there and we can
//  call it from any SwiftUI view without friction.
//
//  Usage:
//      HapticManager.shared.impact(.light)
//      HapticManager.shared.success()
//      HapticManager.shared.selectionChanged()
//

import UIKit

@MainActor
final class HapticManager {
    static let shared = HapticManager()

    // Pre-allocated generators — preparing and reusing is more efficient
    // than constructing a new one on every tap.
    private let lightImpact = UIImpactFeedbackGenerator(style: .light)
    private let mediumImpact = UIImpactFeedbackGenerator(style: .medium)
    private let heavyImpact = UIImpactFeedbackGenerator(style: .heavy)
    private let softImpact = UIImpactFeedbackGenerator(style: .soft)
    private let rigidImpact = UIImpactFeedbackGenerator(style: .rigid)
    private let notification = UINotificationFeedbackGenerator()
    private let selection = UISelectionFeedbackGenerator()

    private init() {}

    /// Physical impact feedback (buttons, confirmed swipes).
    func impact(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .light) {
        switch style {
        case .light:
            lightImpact.impactOccurred()
        case .medium:
            mediumImpact.impactOccurred()
        case .heavy:
            heavyImpact.impactOccurred()
        case .soft:
            softImpact.impactOccurred()
        case .rigid:
            rigidImpact.impactOccurred()
        @unknown default:
            lightImpact.impactOccurred()
        }
    }

    /// Success notification (transaction saved, goal reached).
    func success() {
        notification.notificationOccurred(.success)
    }

    /// Warning notification (budget at threshold).
    func warning() {
        notification.notificationOccurred(.warning)
    }

    /// Error notification (validation failed).
    func error() {
        notification.notificationOccurred(.error)
    }

    /// Selection changed (categories, segments, picker).
    func selectionChanged() {
        selection.selectionChanged()
    }

    /// Pre-prepare the generators. Call before a predictable burst of
    /// haptics (e.g. when opening a transaction capture sheet).
    func prepare() {
        lightImpact.prepare()
        mediumImpact.prepare()
        notification.prepare()
        selection.prepare()
    }
}
