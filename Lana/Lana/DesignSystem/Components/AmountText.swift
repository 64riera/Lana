//
//  AmountText.swift
//  Lana
//
//  Renders a monetary amount with:
//   - automatic formatting via `CurrencyFormatter`
//   - semantic color (income → green, expense → red, neutral → text)
//   - optional `+` / `−` sign for income/expense
//   - predefined sizes (`hero`, `large`, `medium`, `small`)
//
//  This is the only view that features should use to display money.
//  Centralizing here lets us change format, sign, color or "hide" mode
//  from a single place.
//

import Foundation
import SwiftUI

struct AmountText: View {
    enum Kind: Sendable {
        case income
        case expense
        case neutral
    }

    enum Size: Sendable {
        case hero
        case large
        case medium
        case small

        var font: Font {
            switch self {
            case .hero: .lanaAmountHero
            case .large: .lanaAmountLarge
            case .medium: .lanaAmountMedium
            case .small: .lanaAmountSmall
            }
        }
    }

    @Environment(\.hideAmounts) private var hideAmounts

    let amount: Decimal
    let kind: Kind
    var formatter: CurrencyFormatter = .mxn
    var size: Size = .medium
    var showSign: Bool = true
    var compact: Bool = false

    var body: some View {
        Text(displayString)
            .font(size.font)
            .foregroundStyle(color)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
    }

    private var displayString: String {
        if hideAmounts {
            return formatter.redactedString(from: amount)
        }
        // The formatter already adds a `−` for negatives, but we want
        // to control the `+` for income as well, so we always work
        // against the absolute value and prepend the sign ourselves.
        let absoluteAmount = abs(amount)
        let formatted = compact
            ? formatter.compactString(from: absoluteAmount)
            : formatter.string(from: absoluteAmount)

        guard showSign else { return formatted }
        return switch kind {
        case .income: "+\(formatted)"
        case .expense: "−\(formatted)"
        case .neutral: formatted
        }
    }

    private var color: Color {
        switch kind {
        case .income: .lanaIncome
        case .expense: .lanaExpense
        case .neutral: .lanaPrimaryText
        }
    }
}

#Preview("AmountText") {
    VStack(alignment: .trailing, spacing: LanaSpacing.lg) {
        AmountText(amount: 12_345.67, kind: .neutral, size: .hero)
        AmountText(amount: 25_000, kind: .income, size: .large)
        AmountText(amount: 1_234.50, kind: .expense, size: .medium)
        AmountText(amount: 85, kind: .expense, size: .small)
        AmountText(amount: 12_345, kind: .neutral, size: .hero, compact: true)
        AmountText(amount: 999.99, kind: .income, size: .medium, showSign: false)
    }
    .padding(LanaSpacing.xl)
    .background(Color.lanaBackground)
}
