//
//  BudgetProgressBar.swift
//  Lana
//
//  Horizontal progress bar with a color that shifts as spending
//  approaches the cap:
//   - up to 75%   → accent (green)
//   - 75% to 90%  → warning (amber)
//   - 90% to 100% → expense (red)
//   - over 100%   → expense, fully filled (clamped)
//
//  Kept feature-private to Budgets because no other surface uses
//  this exact bar yet. Will graduate to the design system the third
//  time another feature needs the same shape.
//

import SwiftUI

struct BudgetProgressBar: View {
    let fraction: Double

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.lanaSecondaryBackground)
                Capsule()
                    .fill(barColor)
                    .frame(width: geometry.size.width * clampedFraction)
            }
        }
        .frame(height: 10)
    }

    private var clampedFraction: Double {
        min(max(fraction, 0), 1)
    }

    private var barColor: Color {
        switch fraction {
        case ..<0.75: return .lanaAccent
        case ..<0.90: return .lanaWarning
        default: return .lanaExpense
        }
    }
}

#Preview("BudgetProgressBar") {
    VStack(spacing: LanaSpacing.lg) {
        BudgetProgressBar(fraction: 0.25)
        BudgetProgressBar(fraction: 0.6)
        BudgetProgressBar(fraction: 0.8)
        BudgetProgressBar(fraction: 0.95)
        BudgetProgressBar(fraction: 1.2)
    }
    .padding(LanaSpacing.xl)
    .background(Color.lanaBackground)
}
