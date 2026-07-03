//
//  Colors.swift
//  Lana
//
//  Semantic palette. Views must ONLY use `Color.lanaXxx` tokens, never
//  hardcoded colors. If you need a new color, add it here with its
//  light/dark variant.
//
//  Strategy:
//   - Backgrounds, separators and neutral text → system colors
//     (`.systemBackground`, `.label`, etc.) so Dynamic Type, accessibility
//     and dark mode are supported automatically.
//   - Brand + semantics (income/expense/warning/info) → defined in code
//     with explicit light/dark variants for full control.
//

import SwiftUI
import UIKit

extension Color {
    // MARK: - Brand

    /// Lana brand color. Confident emerald green, evocative of money.
    /// Will become user-configurable in a later phase (Settings).
    static let lanaAccent = Color.lanaDynamic(light: 0x00B383, dark: 0x2DD89B)

    // MARK: - Semantic

    /// Green for incoming money. Lighter / more luminous in dark mode for
    /// readability.
    static let lanaIncome = Color.lanaDynamic(light: 0x16A34A, dark: 0x4ADE80)

    /// Red for expenses. Coral tone in dark mode to avoid oversaturation.
    static let lanaExpense = Color.lanaDynamic(light: 0xDC2626, dark: 0xF87171)

    /// Amber for warnings (budget at 75%, due dates approaching).
    static let lanaWarning = Color.lanaDynamic(light: 0xD97706, dark: 0xFBBF24)

    /// Informational blue (tips, hints).
    static let lanaInfo = Color.lanaDynamic(light: 0x2563EB, dark: 0x60A5FA)

    /// Success green (goal reached, transfer confirmed).
    static let lanaSuccess = Color.lanaDynamic(light: 0x059669, dark: 0x34D399)

    // MARK: - Backgrounds (system)

    static let lanaBackground = Color(uiColor: .systemBackground)
    static let lanaSecondaryBackground = Color(uiColor: .secondarySystemBackground)
    static let lanaTertiaryBackground = Color(uiColor: .tertiarySystemBackground)
    static let lanaGroupedBackground = Color(uiColor: .systemGroupedBackground)
    static let lanaSecondaryGroupedBackground = Color(uiColor: .secondarySystemGroupedBackground)

    // MARK: - Text (system)

    static let lanaPrimaryText = Color(uiColor: .label)
    static let lanaSecondaryText = Color(uiColor: .secondaryLabel)
    static let lanaTertiaryText = Color(uiColor: .tertiaryLabel)
    static let lanaQuaternaryText = Color(uiColor: .quaternaryLabel)
    static let lanaPlaceholderText = Color(uiColor: .placeholderText)

    // MARK: - Separators and fills

    static let lanaSeparator = Color(uiColor: .separator)
    static let lanaOpaqueSeparator = Color(uiColor: .opaqueSeparator)
    static let lanaFill = Color(uiColor: .systemFill)
    static let lanaSecondaryFill = Color(uiColor: .secondarySystemFill)
    static let lanaTertiaryFill = Color(uiColor: .tertiarySystemFill)

    // MARK: - Dynamic color helper

    /// Builds a Color that automatically switches between light and dark
    /// mode.
    /// - Parameters:
    ///   - light: hex in 0xRRGGBB format for light mode
    ///   - dark: hex in 0xRRGGBB format for dark mode
    static func lanaDynamic(light: UInt32, dark: UInt32) -> Color {
        // Pre-create both UIColor variants eagerly. The dynamic
        // provider closure is marked @Sendable to break @MainActor
        // isolation inheritance — SwiftUI's async render thread
        // resolves dynamic colors off the main thread and Swift 6
        // strict concurrency asserts if the closure is actor-isolated.
        let lightColor = UIColor(lanaHex: light)
        let darkColor = UIColor(lanaHex: dark)
        return Color(uiColor: UIColor { @Sendable trait in
            trait.userInterfaceStyle == .dark ? darkColor : lightColor
        })
    }

    /// Parses a hex string ("0xF59E0B" or "F59E0B" or "#F59E0B") into a
    /// Color. Returns `lanaAccent` on parse failure so the UI never
    /// renders an empty space — categories carry hex strings on the
    /// model and we need a graceful fallback for malformed values.
    static func lanaHex(_ string: String) -> Color {
        var trimmed = string.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.hasPrefix("#") { trimmed.removeFirst() }
        if trimmed.lowercased().hasPrefix("0x") { trimmed.removeFirst(2) }
        guard let value = UInt32(trimmed, radix: 16) else { return .lanaAccent }
        return Color(uiColor: UIColor(lanaHex: value))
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
