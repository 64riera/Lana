//
//  PressFeedback.swift
//  Lana
//
//  Standard "pressed" micro-interaction for every tappable Lana
//  surface (buttons, custom card buttons, future tappable rows).
//
//  Centralizing it here makes the press feel uniform across the whole
//  app and lets us tune scale, opacity, animation curve and haptic
//  intensity from a single place.
//

import SwiftUI

extension View {
    /// Applies the standard Lana press-feedback animation: scales the
    /// view down a touch, dims it, and fires a light haptic on the
    /// rising edge of `isPressed`.
    func lanaPressFeedback(isPressed: Bool) -> some View {
        modifier(PressFeedbackModifier(isPressed: isPressed))
    }
}

private struct PressFeedbackModifier: ViewModifier {
    let isPressed: Bool

    func body(content: Content) -> some View {
        content
            .scaleEffect(isPressed ? LanaOpacity.pressedScale : 1)
            .opacity(isPressed ? LanaOpacity.pressed : 1)
            .animation(LanaAnimation.snappy, value: isPressed)
            .onChange(of: isPressed) { _, pressed in
                if pressed {
                    HapticManager.shared.impact(.light)
                }
            }
    }
}
