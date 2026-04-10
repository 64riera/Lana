//
//  PremiumGate.swift
//  Lana
//
//  Environment key for isPremium + a view modifier that shows the
//  paywall when a non-premium user taps a locked feature.
//

import SwiftUI

// MARK: - Environment keys

extension EnvironmentValues {
    @Entry var isPremium: Bool = false
    @Entry var premiumManager: PremiumManager? = nil
}

// MARK: - Premium gate modifier

extension View {
    /// Wraps a view so that tapping it presents the paywall when
    /// the user is not Premium. When Premium, the view behaves
    /// normally.
    ///
    /// Use on buttons and NavigationLinks that lead to premium-only
    /// features.
    func premiumGate(
        isPresented: Binding<Bool>
    ) -> some View {
        modifier(PremiumGateModifier(showPaywall: isPresented))
    }
}

private struct PremiumGateModifier: ViewModifier {
    @Environment(\.isPremium) private var isPremium
    @Binding var showPaywall: Bool

    func body(content: Content) -> some View {
        content
            .sheet(isPresented: $showPaywall) {
                PaywallView()
            }
    }
}

// MARK: - Premium badge

/// Small "PRO" label shown next to premium-only features.
struct PremiumBadge: View {
    var body: some View {
        Text("PRO")
            .font(.system(.caption2, design: .rounded, weight: .bold))
            .foregroundStyle(.white)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background {
                Capsule().fill(
                    LinearGradient(
                        colors: [Color.lanaAccent, Color.lanaAccent.opacity(0.7)],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
            }
    }
}
