//
//  StreakCard.swift
//  Lana
//
//  Compact horizontal card that shows the user's current logging
//  streak on the dashboard. Pure presentation — receives a StreakState
//  and renders the appropriate visual.
//
//  States:
//   - active:  amber flame + count + checkmark
//   - atRisk:  pulsing flame + "log today" nudge
//   - broken:  dimmed card + "start a new streak"
//   - none:    hidden (returns EmptyView)
//

import SwiftUI

struct StreakCard: View {
    let state: StreakState

    @State private var isPulsing = false

    var body: some View {
        switch state {
        case .none:
            EmptyView()
        case .active(let days):
            activeCard(days: days)
        case .atRisk(let days):
            atRiskCard(days: days)
        case .broken:
            brokenCard()
        }
    }

    // MARK: - Active

    private func activeCard(days: Int) -> some View {
        Card(padding: LanaSpacing.md) {
            HStack(spacing: LanaSpacing.sm) {
                flameIcon(color: .lanaWarning)
                streakCount(days)
                Spacer()
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 20))
                    .foregroundStyle(Color.lanaSuccess)
            }
        }
    }

    // MARK: - At Risk

    private func atRiskCard(days: Int) -> some View {
        Card(padding: LanaSpacing.md) {
            HStack(spacing: LanaSpacing.sm) {
                flameIcon(color: .lanaWarning)
                    .opacity(isPulsing ? 0.5 : 1.0)
                    .animation(
                        .easeInOut(duration: 1.0).repeatForever(autoreverses: true),
                        value: isPulsing
                    )
                VStack(alignment: .leading, spacing: LanaSpacing.xxs) {
                    streakCount(days)
                    Text("Log today to keep your streak")
                        .font(.lanaCaption)
                        .foregroundStyle(Color.lanaSecondaryText)
                }
                Spacer()
            }
        }
        .onAppear { isPulsing = true }
    }

    // MARK: - Broken

    private func brokenCard() -> some View {
        Card(padding: LanaSpacing.md) {
            HStack(spacing: LanaSpacing.sm) {
                flameIcon(color: .lanaSecondaryText)
                Text("Start a new streak")
                    .font(.lanaSubheadline)
                    .foregroundStyle(Color.lanaSecondaryText)
                Spacer()
            }
        }
        .opacity(0.7)
    }

    // MARK: - Shared pieces

    private func flameIcon(color: Color) -> some View {
        Image(systemName: "flame.fill")
            .font(.system(size: 22, weight: .semibold))
            .foregroundStyle(color)
    }

    private func streakCount(_ days: Int) -> some View {
        HStack(spacing: LanaSpacing.xs) {
            Text(verbatim: "\(days)")
                .font(.lanaAmountMedium)
                .foregroundStyle(Color.lanaPrimaryText)
            Text("day streak")
                .font(.lanaSubheadline)
                .foregroundStyle(Color.lanaSecondaryText)
        }
    }
}

#Preview("Streak States") {
    ScrollView {
        VStack(spacing: LanaSpacing.lg) {
            StreakCard(state: .active(days: 12))
            StreakCard(state: .atRisk(days: 7))
            StreakCard(state: .broken(previousBest: 14))
            StreakCard(state: .none)
        }
        .padding(LanaSpacing.lg)
    }
    .background(Color.lanaBackground)
}
