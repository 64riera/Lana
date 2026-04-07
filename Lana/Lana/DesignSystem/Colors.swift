//
//  Colors.swift
//  Lana
//
//  Paleta semántica. Las vistas SOLO deben usar tokens `Color.lanaXxx`,
//  nunca colores hardcoded. Si necesitas un color nuevo, agrégalo aquí
//  con su variante light/dark.
//
//  Estrategia:
//   - Backgrounds, separadores y texto neutro → colores de sistema
//     (`.systemBackground`, `.label`, etc.) para soportar Dynamic Type,
//     accesibilidad y dark mode automáticamente.
//   - Brand + semánticos (income/expense/warning/info) → definidos en
//     código con variantes light/dark explícitas para tener control total.
//

import SwiftUI
import UIKit

extension Color {
    // MARK: - Brand

    /// Color de marca de Lana. Verde-esmeralda confiado, evoca dinero.
    /// Configurable a futuro (Fase 12 / Settings).
    static let lanaAccent = Color.lanaDynamic(light: 0x00B383, dark: 0x2DD89B)

    // MARK: - Semánticos

    /// Verde para ingresos. Más claro/luminoso en dark mode para legibilidad.
    static let lanaIncome = Color.lanaDynamic(light: 0x16A34A, dark: 0x4ADE80)

    /// Rojo para gastos. Tono coral en dark mode para evitar saturación.
    static let lanaExpense = Color.lanaDynamic(light: 0xDC2626, dark: 0xF87171)

    /// Ámbar para advertencias (presupuesto al 75%, fechas próximas).
    static let lanaWarning = Color.lanaDynamic(light: 0xD97706, dark: 0xFBBF24)

    /// Azul informativo (tips, hints).
    static let lanaInfo = Color.lanaDynamic(light: 0x2563EB, dark: 0x60A5FA)

    /// Verde de éxito (meta alcanzada, transferencia confirmada).
    static let lanaSuccess = Color.lanaDynamic(light: 0x059669, dark: 0x34D399)

    // MARK: - Backgrounds (sistema)

    static let lanaBackground = Color(uiColor: .systemBackground)
    static let lanaSecondaryBackground = Color(uiColor: .secondarySystemBackground)
    static let lanaTertiaryBackground = Color(uiColor: .tertiarySystemBackground)
    static let lanaGroupedBackground = Color(uiColor: .systemGroupedBackground)
    static let lanaSecondaryGroupedBackground = Color(uiColor: .secondarySystemGroupedBackground)

    // MARK: - Texto (sistema)

    static let lanaPrimaryText = Color(uiColor: .label)
    static let lanaSecondaryText = Color(uiColor: .secondaryLabel)
    static let lanaTertiaryText = Color(uiColor: .tertiaryLabel)
    static let lanaQuaternaryText = Color(uiColor: .quaternaryLabel)
    static let lanaPlaceholderText = Color(uiColor: .placeholderText)

    // MARK: - Separadores y fills

    static let lanaSeparator = Color(uiColor: .separator)
    static let lanaOpaqueSeparator = Color(uiColor: .opaqueSeparator)
    static let lanaFill = Color(uiColor: .systemFill)
    static let lanaSecondaryFill = Color(uiColor: .secondarySystemFill)
    static let lanaTertiaryFill = Color(uiColor: .tertiarySystemFill)

    // MARK: - Helper de creación dinámica

    /// Crea un Color que cambia automáticamente entre light y dark mode.
    /// - Parameters:
    ///   - light: hex en formato 0xRRGGBB para modo claro
    ///   - dark: hex en formato 0xRRGGBB para modo oscuro
    static func lanaDynamic(light: UInt32, dark: UInt32) -> Color {
        Color(uiColor: UIColor { trait in
            UIColor(lanaHex: trait.userInterfaceStyle == .dark ? dark : light)
        })
    }
}

private extension UIColor {
    convenience init(lanaHex: UInt32) {
        self.init(
            red: CGFloat((lanaHex >> 16) & 0xFF) / 255,
            green: CGFloat((lanaHex >> 8) & 0xFF) / 255,
            blue: CGFloat(lanaHex & 0xFF) / 255,
            alpha: 1.0
        )
    }
}
