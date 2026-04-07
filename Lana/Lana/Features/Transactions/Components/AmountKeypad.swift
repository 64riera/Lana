//
//  AmountKeypad.swift
//  Lana
//
//  Calculator-style numeric keypad for the new-transaction sheet.
//  Built from scratch (instead of relying on the system keyboard) so
//  the buttons can be huge — the #1 friction point in finance apps is
//  fumbling tiny number keys. Big keys + haptics = sub-5-second entry.
//
//  Design notes:
//   - 3×4 grid: digits 1-9, decimal separator, 0, backspace.
//   - Operates on a `String` buffer (`@Binding`) instead of a `Decimal`
//     so the user can type "12." and see the dot before they enter the
//     fractional digits. Conversion to `Decimal` happens at save time
//     in the view model — UI keeps a string, model keeps a number.
//   - Decimal separator is locale-aware (`,` in es-MX, `.` in en-US).
//     The buffer always stores `.` internally; only the displayed key
//     label changes per locale.
//   - Light haptic on every press for tactile feedback.
//

import SwiftUI

struct AmountKeypad: View {
    @Binding var buffer: String

    /// Called when the user types into an empty buffer or after a
    /// backspace clears it. Lets the parent reset any "previous value"
    /// hint UI in the same gesture.
    var onEdit: (() -> Void)? = nil

    /// Locale's decimal separator (",", ".") for the dot key label.
    /// The buffer itself always uses "." for parsing simplicity.
    private var decimalSeparator: String {
        Locale.current.decimalSeparator ?? "."
    }

    var body: some View {
        let columns = [
            GridItem(.flexible(), spacing: LanaSpacing.sm),
            GridItem(.flexible(), spacing: LanaSpacing.sm),
            GridItem(.flexible(), spacing: LanaSpacing.sm),
        ]

        LazyVGrid(columns: columns, spacing: LanaSpacing.sm) {
            ForEach(1...9, id: \.self) { digit in
                key(label: "\(digit)") { append("\(digit)") }
            }
            key(label: decimalSeparator) { appendDot() }
            key(label: "0") { append("0") }
            key(systemImage: "delete.left.fill") { backspace() }
        }
        .padding(.horizontal, LanaSpacing.md)
    }

    // MARK: - Buffer mutations

    private func append(_ token: String) {
        // Cap the integer part at 12 digits — beyond that the display
        // stops fitting on screen and is meaningless for personal
        // finance use cases.
        let integerPart = buffer.split(separator: ".").first.map(String.init) ?? buffer
        if !buffer.contains(".") && integerPart.count >= 12 { return }

        // Avoid leading zeroes ("0", "07" → "7"); typing "0" twice
        // should not produce "00".
        if buffer == "0" { buffer = token } else { buffer += token }

        // Cap the fractional part at 2 digits.
        if let dot = buffer.firstIndex(of: ".") {
            let fraction = buffer[buffer.index(after: dot)...]
            if fraction.count > 2 { buffer.removeLast() }
        }
        HapticManager.shared.impact(.light)
        onEdit?()
    }

    private func appendDot() {
        guard !buffer.contains(".") else { return }
        if buffer.isEmpty { buffer = "0" }
        buffer += "."
        HapticManager.shared.impact(.light)
        onEdit?()
    }

    private func backspace() {
        guard !buffer.isEmpty else { return }
        buffer.removeLast()
        HapticManager.shared.impact(.light)
        onEdit?()
    }

    // MARK: - Key

    private func key(label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(verbatim: label)
                .font(.system(size: 28, weight: .regular, design: .rounded))
                .foregroundStyle(Color.lanaPrimaryText)
                .frame(maxWidth: .infinity)
                .frame(height: LanaSize.keypadButton)
                .background {
                    RoundedRectangle(cornerRadius: LanaRadius.lg, style: .continuous)
                        .fill(Color.lanaSecondaryBackground)
                }
        }
        .buttonStyle(.plain)
    }

    private func key(systemImage: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 24, weight: .regular))
                .foregroundStyle(Color.lanaSecondaryText)
                .frame(maxWidth: .infinity)
                .frame(height: LanaSize.keypadButton)
                .background {
                    RoundedRectangle(cornerRadius: LanaRadius.lg, style: .continuous)
                        .fill(Color.lanaSecondaryBackground)
                }
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Buffer helpers
//
// Pure functions kept here so the form view model can convert between
// the string buffer and a `Decimal` without depending on SwiftUI types.

enum AmountBuffer {
    /// Parses the keypad buffer ("0", "12", "12.5", ".50", "") into
    /// a non-negative `Decimal`. Returns `0` for empty/invalid input.
    static func decimal(from buffer: String) -> Decimal {
        guard !buffer.isEmpty else { return 0 }
        let normalized = buffer.hasSuffix(".") ? String(buffer.dropLast()) : buffer
        return Decimal(string: normalized, locale: Locale(identifier: "en_US_POSIX")) ?? 0
    }

    /// Inverse: turns a `Decimal` into a buffer string suitable for
    /// pre-loading the keypad in edit mode. Strips trailing zeroes
    /// past the decimal point so "12.50" becomes "12.5", but keeps
    /// "12.00" as "12".
    static func buffer(from amount: Decimal) -> String {
        if amount == 0 { return "" }
        let formatted = amount.formatted(
            .number.precision(.fractionLength(0...2))
                .grouping(.never)
                .locale(Locale(identifier: "en_US_POSIX"))
        )
        return formatted
    }
}

#Preview("AmountKeypad") {
    @Previewable @State var buffer: String = "0"
    VStack {
        Text(verbatim: buffer.isEmpty ? "0" : buffer)
            .font(.lanaAmountHero)
            .padding(LanaSpacing.xl)
        AmountKeypad(buffer: $buffer)
    }
    .background(Color.lanaBackground)
}
