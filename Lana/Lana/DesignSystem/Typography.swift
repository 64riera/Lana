//
//  Typography.swift
//  Lana
//
//  Type system. Every style is **Dynamic Type aware**: it uses
//  `Font.system(_:design:weight:)` with a base text style, so the size
//  scales automatically with the user's preferred text size.
//
//  Convention:
//   - `lanaDisplay` / `lanaTitle*` / `lanaHeadline` → headings (rounded).
//   - `lanaBody*` / `lanaCallout` / `lanaSubheadline` → body (default).
//   - `lanaFootnote` / `lanaCaption*` → metadata, helpers.
//   - `lanaAmount*` → monetary numbers. Always `monospacedDigit()` so
//     that columns of figures stay perfectly aligned.
//

import SwiftUI

extension Font {
    // MARK: - Headings (rounded, expressive)

    static let lanaDisplay = Font.system(.largeTitle, design: .rounded, weight: .bold)
    static let lanaTitle = Font.system(.title, design: .rounded, weight: .bold)
    static let lanaTitle2 = Font.system(.title2, design: .rounded, weight: .semibold)
    static let lanaTitle3 = Font.system(.title3, design: .rounded, weight: .semibold)
    static let lanaHeadline = Font.system(.headline, design: .default, weight: .semibold)

    // MARK: - Body

    static let lanaBody = Font.system(.body, design: .default, weight: .regular)
    static let lanaBodyEmphasis = Font.system(.body, design: .default, weight: .medium)
    static let lanaCallout = Font.system(.callout, design: .default, weight: .regular)
    static let lanaSubheadline = Font.system(.subheadline, design: .default, weight: .regular)
    static let lanaSubheadlineEmphasis = Font.system(.subheadline, design: .default, weight: .semibold)

    // MARK: - Detail

    static let lanaFootnote = Font.system(.footnote, design: .default, weight: .regular)
    static let lanaCaption = Font.system(.caption, design: .default, weight: .regular)
    static let lanaCaptionEmphasis = Font.system(.caption, design: .default, weight: .semibold)
    static let lanaCaption2 = Font.system(.caption2, design: .default, weight: .regular)

    // MARK: - Amounts (monetary numbers)

    /// Dashboard hero: total balance.
    static let lanaAmountHero = Font.system(.largeTitle, design: .rounded, weight: .bold)
        .monospacedDigit()

    /// Large cards: spent this month, income this month.
    static let lanaAmountLarge = Font.system(.title, design: .rounded, weight: .semibold)
        .monospacedDigit()

    /// Transaction rows, medium cards.
    static let lanaAmountMedium = Font.system(.title3, design: .rounded, weight: .semibold)
        .monospacedDigit()

    /// Inline within text and compact rows.
    static let lanaAmountSmall = Font.system(.body, design: .rounded, weight: .medium)
        .monospacedDigit()
}
