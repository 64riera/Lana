//
//  LanaButton.swift
//  Lana
//
//  Primary and secondary button styles. Implemented as `ButtonStyle`
//  (the SwiftUI-idiomatic way) so any `Button` can adopt them with
//  `.buttonStyle(.lanaPrimary)`.
//
//  Both styles share the same layout shell and the same press feel
//  (delegated to `lanaPressFeedback`). They differ only in foreground
//  color and background fill — captured by a small private helper
//  modifier so each style body stays declarative and short.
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
            .modifier(
                LanaButtonShell(
                    foreground: .white,
                    background: AnyShapeStyle(Color.lanaAccent),
                    fullWidth: fullWidth,
                    isEnabled: isEnabled
                )
            )
            .lanaPressFeedback(isPressed: configuration.isPressed)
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
            .modifier(
                LanaButtonShell(
                    foreground: Color.lanaAccent,
                    background: AnyShapeStyle(Color.lanaAccent.opacity(LanaOpacity.subtleTint)),
                    fullWidth: fullWidth,
                    isEnabled: isEnabled
                )
            )
            .lanaPressFeedback(isPressed: configuration.isPressed)
    }
}

// MARK: - Shared shell
//
// Captures the layout and disabled-state logic that both Lana button
// styles share. Differing parameters (foreground / background) are
// passed in. Anything that should feel identical across every button
// — padding, font, height, disabled fade — lives here.

private struct LanaButtonShell: ViewModifier {
    let foreground: Color
    let background: AnyShapeStyle
    let fullWidth: Bool
    let isEnabled: Bool

    func body(content: Content) -> some View {
        content
            .font(.lanaBodyEmphasis)
            .foregroundStyle(foreground)
            .padding(.horizontal, LanaSpacing.xl)
            .padding(.vertical, LanaSpacing.md)
            .frame(
                maxWidth: fullWidth ? .infinity : nil,
                minHeight: LanaSize.buttonHeight
            )
            .background {
                RoundedRectangle(cornerRadius: LanaRadius.lg, style: .continuous)
                    .fill(background)
            }
            .opacity(isEnabled ? 1 : LanaOpacity.disabled)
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
