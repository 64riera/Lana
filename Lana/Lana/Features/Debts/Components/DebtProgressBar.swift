//
//  DebtProgressBar.swift
//  Lana
//
//  Horizontal progress bar for debt payoff. Color shifts from red
//  (early) to green (almost paid off) — the inverse of the budget
//  bar, since for debts more progress is better.
//

import SwiftUI

struct DebtProgressBar: View {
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
        case ..<0.25: .lanaExpense
        case ..<0.50: .lanaWarning
        case ..<0.75: .lanaAccent
        default: .lanaSuccess
        }
    }
}
