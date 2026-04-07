//
//  LanaButton.swift
//  Lana
//
//  Estilos de botón primario y secundario. Implementados como
//  `ButtonStyle` (la forma idiomática de SwiftUI) para que cualquier
//  `Button` los pueda adoptar con `.buttonStyle(.lanaPrimary)`.
//
//  Ambos estilos:
//   - disparan háptico en pressed
//   - reaccionan visualmente al press (escala + opacidad)
//   - respetan el estado disabled del Environment
//   - soportan icono SF Symbol opcional como prefix
//

import SwiftUI

// MARK: - PrimaryButton

/// Botón filled con color de marca. Para la acción principal de cada
/// pantalla (Guardar, Continuar, Agregar transacción).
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

/// Botón tinted (fill suave del color de marca). Para acciones
/// secundarias junto a un primario, o aisladas de menor jerarquía.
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
        Button("Agregar transacción") {}
            .buttonStyle(.lanaPrimary)

        Button {} label: {
            Label("Continuar", systemImage: "arrow.right")
        }
        .buttonStyle(.lanaPrimary)

        Button("Cancelar") {}
            .buttonStyle(.lanaSecondary)

        Button("Deshabilitado") {}
            .buttonStyle(.lanaPrimary)
            .disabled(true)

        HStack(spacing: LanaSpacing.md) {
            Button("Cancelar") {}
                .buttonStyle(.lanaSecondary)
            Button("Guardar") {}
                .buttonStyle(.lanaPrimary)
        }
    }
    .padding(LanaSpacing.lg)
}
