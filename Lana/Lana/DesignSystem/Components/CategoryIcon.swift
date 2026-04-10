//
//  CategoryIcon.swift
//  Lana
//
//  SF Symbol inside a tinted circle. This is the standard visual
//  representation of a `Category`.
//
//  Sizes:
//   - small: compact list rows
//   - medium: standard transaction rows (default)
//   - large: hero / category detail
//

import SwiftUI

struct CategoryIcon: View {
    enum Size: Sendable {
        case small
        case medium
        case large

        var diameter: CGFloat {
            switch self {
            case .small: 32
            case .medium: 40
            case .large: 56
            }
        }

        var symbolSize: CGFloat {
            switch self {
            case .small: 14
            case .medium: 18
            case .large: 26
            }
        }
    }

    let symbol: String
    let tint: Color
    var size: Size = .medium

    var body: some View {
        ZStack {
            Circle()
                .fill(tint.opacity(LanaOpacity.iconBackground))

            Image(systemName: symbol)
                .font(.system(size: size.symbolSize, weight: .semibold))
                .foregroundStyle(tint)
        }
        .frame(width: size.diameter, height: size.diameter)
        .accessibilityHidden(true)
    }
}

#Preview("CategoryIcon") {
    HStack(spacing: LanaSpacing.lg) {
        VStack(spacing: LanaSpacing.md) {
            CategoryIcon(symbol: "cup.and.saucer.fill", tint: .brown, size: .small)
            CategoryIcon(symbol: "cup.and.saucer.fill", tint: .brown, size: .medium)
            CategoryIcon(symbol: "cup.and.saucer.fill", tint: .brown, size: .large)
        }
        VStack(spacing: LanaSpacing.md) {
            CategoryIcon(symbol: "fork.knife", tint: .orange, size: .small)
            CategoryIcon(symbol: "fork.knife", tint: .orange, size: .medium)
            CategoryIcon(symbol: "fork.knife", tint: .orange, size: .large)
        }
        VStack(spacing: LanaSpacing.md) {
            CategoryIcon(symbol: "house.fill", tint: .blue, size: .small)
            CategoryIcon(symbol: "house.fill", tint: .blue, size: .medium)
            CategoryIcon(symbol: "house.fill", tint: .blue, size: .large)
        }
    }
    .padding(LanaSpacing.xl)
    .background(Color.lanaBackground)
}
