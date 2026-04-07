//
//  Spacing.swift
//  Lana
//
//  Layout tokens: spacing, corner radii, stroke widths and animation
//  durations. Everything is a multiple of 4pt as defined in the plan.
//
//  Do not use magic numbers in views — always `LanaSpacing.lg`, never
//  `padding(16)`. If you need a new value, add it here first and discuss
//  whether it makes sense as part of the system.
//

import SwiftUI

enum LanaSpacing {
    /// 2pt — minimum gaps between icons and small text.
    static let xxs: CGFloat = 2
    /// 4pt — separation between very close elements.
    static let xs: CGFloat = 4
    /// 8pt — standard gap inside a component.
    static let sm: CGFloat = 8
    /// 12pt — gap between related elements.
    static let md: CGFloat = 12
    /// 16pt — base padding for cards and rows.
    static let lg: CGFloat = 16
    /// 24pt — separation between sections.
    static let xl: CGFloat = 24
    /// 32pt — generous separation between blocks.
    static let xxl: CGFloat = 32
    /// 48pt — full-page separators.
    static let xxxl: CGFloat = 48
}

enum LanaRadius {
    /// 6pt — chips, badges.
    static let sm: CGFloat = 6
    /// 10pt — secondary buttons, inputs.
    static let md: CGFloat = 10
    /// 14pt — primary buttons.
    static let lg: CGFloat = 14
    /// 16pt — cards (matching plan §5).
    static let card: CGFloat = 16
    /// 20pt — sheets, modals.
    static let xl: CGFloat = 20
    /// Pill / fully rounded (used by tags and quick-action buttons).
    static let pill: CGFloat = 999
}

enum LanaStroke {
    /// 0.5pt — ultra-thin separators.
    static let hairline: CGFloat = 0.5
    /// 1pt — standard borders.
    static let thin: CGFloat = 1
    /// 1.5pt — emphasis borders.
    static let regular: CGFloat = 1.5
    /// 2pt — active / focus borders.
    static let thick: CGFloat = 2
}

enum LanaAnimation {
    /// Snappy spring for microinteractions (button taps, swipes).
    static let snappy: Animation = .snappy(duration: 0.25, extraBounce: 0.05)
    /// Smooth spring for screen transitions.
    static let smooth: Animation = .smooth(duration: 0.35)
    /// For subtle changes (color, opacity).
    static let subtle: Animation = .easeInOut(duration: 0.2)
}

enum LanaShadow {
    /// Subtle shadow for cards floating on a surface.
    static func card(colorScheme: ColorScheme) -> (color: Color, radius: CGFloat, x: CGFloat, y: CGFloat) {
        let opacity: Double = colorScheme == .dark ? 0.4 : 0.06
        return (Color.black.opacity(opacity), 12, 0, 4)
    }
}

enum LanaOpacity {
    /// Disabled state (buttons, controls).
    static let disabled: Double = 0.4
    /// Press state — slightly dimmed.
    static let pressed: Double = 0.9
    /// Press state — slightly scaled down.
    static let pressedScale: CGFloat = 0.97
    /// Soft tint background (secondary buttons, badges, chips).
    static let subtleTint: Double = 0.12
    /// Tinted icon container (CategoryIcon background disc).
    static let iconBackground: Double = 0.18
    /// Hero illustration / large symbol (EmptyState).
    static let symbolHero: Double = 0.6
}

enum LanaSize {
    /// Apple HIG minimum recommended hit target.
    static let minTouchTarget: CGFloat = 44
    /// Comfortable button height (above HIG min for ergonomics).
    static let buttonHeight: CGFloat = 52
    /// Calculator-style keypad key height. Intentionally larger than
    /// the standard button height — the new-transaction sheet's
    /// fastest-path requires huge tap targets.
    static let keypadButton: CGFloat = 64
}
