//
//  LanaButton.swift
//  Lana
//
//  Primary and secondary button styles. Implemented as `ButtonStyle`
//  (the SwiftUI-idiomatic way) so that any `Button` can adopt them
//  with `.buttonStyle(.lanaPrimary)`.
//
//  Both styles:
//   - fire haptics on press
//   - react visually to press (scale + opacity)
//   - respect the `Environment.isEnabled` state
//   - support an optional SF Symbol icon as prefix via `Label`
//

import SwiftUI

// MARK: - PrimaryButton

/// Filled button using the brand color. For the primary action of each
/// screen (Save, Continue, Add transaction).
struct LanaPrimaryButtonStyle: ButtonStyle {
    var fullWidth: Bool = true

    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.lanaBodyEmphasis)
            .foregroundStyle(Color.white)
            .padding(.horizontal, LanaSpacing.xl)
            .padding(.vertical, LanaSpacing.md)
            .frame(maxWidth: fullWidth ? .infinity : nil, minHeight: 52)
            .background {
                RoundedRectangle(cornerRadius: LanaRadius.lg, style: .continuous)
                    .fill(Color.lanaAccent)
                    .opacity(isEnabled ? 1 : 0.4)
            }
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.9 : 1)
            .animation(LanaAnimation.snappy, value: configuration.isPressed)
            .onChange(of: configuration.isPressed) { _, isPressed in
                if isPressed {
                    HapticManager.shared.impact(.light)
                }
            }
    }
}

// MARK: - SecondaryButton

/// Tinted button (soft fill of the brand color). For secondary actions
/// next to a primary, or standalone lower-emphasis actions.
struct LanaSecondaryButtonStyle: ButtonStyle {
    var fullWidth: Bool = true

    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.lanaBodyEmphasis)
            .foregroundStyle(Color.lanaAccent)
            .padding(.horizontal, LanaSpacing.xl)
            .padding(.vertical, LanaSpacing.md)
            .frame(maxWidth: fullWidth ? .infinity : nil, minHeight: 52)
            .background {
                RoundedRectangle(cornerRadius: LanaRadius.lg, style: .continuous)
                    .fill(Color.lanaAccent.opacity(0.12))
            }
            .opacity(isEnabled ? 1 : 0.4)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.9 : 1)
            .animation(LanaAnimation.snappy, value: configuration.isPressed)
            .onChange(of: configuration.isPressed) { _, isPressed in
                if isPressed {
                    HapticManager.shared.impact(.light)
                }
            }
    }
}

// MARK: - Convenience

extension ButtonStyle where Self == LanaPrimaryButtonStyle {
    static var lanaPrimary: LanaPrimaryButtonStyle { LanaPrimaryButtonStyle() }
    static func lanaPrimary(fullWidth: Bool) -> LanaPrimaryButtonStyle {
        LanaPrimaryButtonStyle(fullWidth: fullWidth)
    }
}

extension ButtonStyle where Self == LanaSecondaryButtonStyle {
    static var lanaSecondary: LanaSecondaryButtonStyle { LanaSecondaryButtonStyle() }
    static func lanaSecondary(fullWidth: Bool) -> LanaSecondaryButtonStyle {
        LanaSecondaryButtonStyle(fullWidth: fullWidth)
    }
}

// MARK: - Preview

#Preview("Buttons") {
    VStack(spacing: LanaSpacing.lg) {
        Button("Add transaction") {}
            .buttonStyle(.lanaPrimary)

        Button {} label: {
            Label("Continue", systemImage: "arrow.right")
        }
        .buttonStyle(.lanaPrimary)

        Button("Cancel") {}
            .buttonStyle(.lanaSecondary)

        Button("Disabled") {}
            .buttonStyle(.lanaPrimary)
            .disabled(true)

        HStack(spacing: LanaSpacing.md) {
            Button("Cancel") {}
                .buttonStyle(.lanaSecondary)
            Button("Save") {}
                .buttonStyle(.lanaPrimary)
        }
    }
    .padding(LanaSpacing.lg)
}
