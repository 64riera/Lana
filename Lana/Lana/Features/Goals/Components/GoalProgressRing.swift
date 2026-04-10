//
//  GoalProgressRing.swift
//  Lana
//
//  Circular progress indicator for savings goals. Visually "gamified
//  without being childish" per the plan-doc: a smooth ring with a
//  gradient fill, percentage in the center, and subtle animation.
//
//  Color changes as the goal approaches completion:
//   - 0–50%: accent
//   - 50–100%: income (green)
//   - 100%+: success (bright green)
//

import SwiftUI

struct GoalProgressRing: View {
    let fraction: Double
    let tint: Color
    var diameter: CGFloat = 80

    var body: some View {
        ZStack {
            // Track
            Circle()
                .stroke(
                    Color.lanaSecondaryBackground,
                    lineWidth: lineWidth
                )
            // Fill
            Circle()
                .trim(from: 0, to: min(fraction, 1.0))
                .stroke(
                    tint,
                    style: StrokeStyle(
                        lineWidth: lineWidth,
                        lineCap: .round
                    )
                )
                .rotationEffect(.degrees(-90))
                .animation(LanaAnimation.smooth, value: fraction)

            // Center label
            Text(verbatim: percentLabel)
                .font(.system(
                    size: diameter * 0.22,
                    weight: .semibold,
                    design: .rounded
                ))
                .foregroundStyle(Color.lanaPrimaryText)
                .monospacedDigit()
        }
        .frame(width: diameter, height: diameter)
    }

    private var lineWidth: CGFloat {
        diameter * 0.12
    }

    private var percentLabel: String {
        "\(Int((min(fraction, 9.99) * 100).rounded()))%"
    }
}

#Preview("GoalProgressRing") {
    HStack(spacing: LanaSpacing.xl) {
        GoalProgressRing(fraction: 0.0, tint: .lanaAccent)
        GoalProgressRing(fraction: 0.35, tint: .lanaAccent)
        GoalProgressRing(fraction: 0.78, tint: .lanaIncome)
        GoalProgressRing(fraction: 1.0, tint: .lanaSuccess)
    }
    .padding(LanaSpacing.xl)
    .background(Color.lanaBackground)
}
