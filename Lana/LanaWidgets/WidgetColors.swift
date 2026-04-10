//
//  WidgetColors.swift
//  LanaWidgets
//
//  Minimal color definitions for the widget extension. Mirrors the
//  main app's semantic palette without importing UIKit (widgets use
//  SwiftUI-only rendering).
//

import SwiftUI

extension Color {
    static let lanaAccent = Color(red: 0x00 / 255, green: 0xB3 / 255, blue: 0x83 / 255)
    static let lanaIncome = Color(red: 0x16 / 255, green: 0xA3 / 255, blue: 0x4A / 255)
    static let lanaExpense = Color(red: 0xDC / 255, green: 0x26 / 255, blue: 0x26 / 255)

    /// Parses "0xRRGGBB" or "RRGGBB" or "#RRGGBB" into a Color.
    static func widgetHex(_ string: String) -> Color {
        var trimmed = string.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.hasPrefix("#") { trimmed.removeFirst() }
        if trimmed.lowercased().hasPrefix("0x") { trimmed.removeFirst(2) }
        guard let value = UInt32(trimmed, radix: 16) else { return .lanaAccent }
        return Color(
            red: Double((value >> 16) & 0xFF) / 255,
            green: Double((value >> 8) & 0xFF) / 255,
            blue: Double(value & 0xFF) / 255
        )
    }
}
