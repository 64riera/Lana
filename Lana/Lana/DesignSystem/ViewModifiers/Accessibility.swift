//
//  Accessibility.swift
//  Lana
//
//  Accessibility helpers used across the app. Centralizes common
//  patterns so accessibility is consistent and easy to maintain.
//

import SwiftUI

// MARK: - Reduced motion

extension View {
    /// Applies `animation` only when the user has not enabled
    /// "Reduce Motion" in Accessibility settings.
    func lanaAnimation<V: Equatable>(_ animation: Animation, value: V) -> some View {
        modifier(ReducedMotionAnimationModifier(animation: animation, value: value))
    }
}

private struct ReducedMotionAnimationModifier<V: Equatable>: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let animation: Animation
    let value: V

    func body(content: Content) -> some View {
        content.animation(reduceMotion ? nil : animation, value: value)
    }
}

// MARK: - Monetary amount accessibility

extension AmountText {
    /// Creates an `AmountText` with a proper accessibility label that
    /// reads the amount naturally (e.g. "Income $500" instead of
    /// "+$500.00").
    func amountAccessibility() -> some View {
        let kindLabel: String = switch kind {
        case .income: String(localized: "Income")
        case .expense: String(localized: "Expense")
        case .neutral: String(localized: "Amount")
        }
        let formatted = formatter.string(from: abs(amount))
        return self.accessibilityLabel("\(kindLabel) \(formatted)")
    }
}
