//
//  PaywallView.swift
//  Lana
//
//  Beautiful paywall screen presented when a non-premium user taps a
//  locked feature or navigates to it from Settings. Shows the value
//  proposition, pricing tiers, and a restore button.
//
//  Design: minimal, Linear-inspired. Gradient header, feature list,
//  three plan cards (monthly / annual / lifetime), restore link.
//

import StoreKit
import SwiftUI

struct PaywallView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.premiumManager) private var premiumManager

    @State private var selectedProductID: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: LanaSpacing.xxl) {
                    header
                    featureList
                    pricingCards
                    purchaseButton
                    restoreButton
                }
                .padding(.horizontal, LanaSpacing.lg)
                .padding(.bottom, LanaSpacing.xxxl)
            }
            .background(Color.lanaBackground)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title3)
                            .foregroundStyle(Color.lanaSecondaryText)
                    }
                }
            }
            .task {
                await premiumManager?.loadProducts()
                // Default to annual (best value).
                if selectedProductID == nil {
                    selectedProductID = PremiumManager.ProductID.annual
                }
            }
            .alert(
                "Something went wrong",
                isPresented: .init(
                    get: { premiumManager?.errorMessage != nil },
                    set: { if !$0 { premiumManager?.errorMessage = nil } }
                )
            ) {
                Button("OK") { premiumManager?.errorMessage = nil }
            } message: {
                if let msg = premiumManager?.errorMessage {
                    Text(verbatim: msg)
                }
            }
            .onChange(of: premiumManager?.isPremium) { _, isPremium in
                if isPremium == true { dismiss() }
            }
        }
    }

    // MARK: - Header

    private var header: some View {
        VStack(spacing: LanaSpacing.lg) {
            Image(systemName: "crown.fill")
                .font(.system(size: 52))
                .foregroundStyle(
                    LinearGradient(
                        colors: [Color.lanaAccent, Color(red: 0.1, green: 0.85, blue: 0.6)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .padding(.top, LanaSpacing.xl)

            Text("Lana Premium")
                .font(.lanaTitle)
                .foregroundStyle(Color.lanaPrimaryText)

            Text("Unlock the full power of your finances")
                .font(.lanaBody)
                .foregroundStyle(Color.lanaSecondaryText)
                .multilineTextAlignment(.center)
        }
    }

    // MARK: - Features

    private var featureList: some View {
        VStack(alignment: .leading, spacing: LanaSpacing.md) {
            featureRow(icon: "icloud.fill", text: "Cloud sync across devices")
            featureRow(icon: "doc.text.viewfinder", text: "Receipt OCR scanning")
            featureRow(icon: "chart.bar.doc.horizontal.fill", text: "Advanced reports & PDF export")
            featureRow(icon: "square.grid.2x2.fill", text: "Extra widgets")
            featureRow(icon: "brain.fill", text: "AI-powered categorization")
            featureRow(icon: "infinity", text: "Unlimited accounts & categories")
        }
        .padding(LanaSpacing.lg)
        .background {
            RoundedRectangle(cornerRadius: LanaRadius.card, style: .continuous)
                .fill(Color.lanaSecondaryBackground)
        }
    }

    private func featureRow(icon: String, text: LocalizedStringKey) -> some View {
        HStack(spacing: LanaSpacing.md) {
            Image(systemName: icon)
                .font(.body)
                .foregroundStyle(Color.lanaAccent)
                .frame(width: 24)
            Text(text)
                .font(.lanaBody)
                .foregroundStyle(Color.lanaPrimaryText)
        }
    }

    // MARK: - Pricing

    private var pricingCards: some View {
        VStack(spacing: LanaSpacing.md) {
            if let product = premiumManager?.monthlyProduct {
                planCard(
                    product: product,
                    title: "Monthly",
                    subtitle: product.displayPrice + " / month",
                    badge: nil
                )
            }
            if let product = premiumManager?.annualProduct {
                let savings = premiumManager?.annualSavingsPercent ?? 0
                planCard(
                    product: product,
                    title: "Annual",
                    subtitle: product.displayPrice + " / year",
                    badge: savings > 0 ? "Save \(savings)%" : nil
                )
            }
            if let product = premiumManager?.lifetimeProduct {
                planCard(
                    product: product,
                    title: "Lifetime",
                    subtitle: product.displayPrice + " once",
                    badge: "Best value"
                )
            }

            if premiumManager?.products.isEmpty == true {
                Text("Loading plans...")
                    .font(.lanaSubheadline)
                    .foregroundStyle(Color.lanaSecondaryText)
            }
        }
    }

    private func planCard(
        product: Product,
        title: LocalizedStringKey,
        subtitle: String,
        badge: String?
    ) -> some View {
        let isSelected = selectedProductID == product.id

        return Button {
            HapticManager.shared.impact(.light)
            selectedProductID = product.id
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: LanaSpacing.xxs) {
                    HStack(spacing: LanaSpacing.sm) {
                        Text(title)
                            .font(.lanaBodyEmphasis)
                            .foregroundStyle(Color.lanaPrimaryText)
                        if let badge {
                            Text(badge)
                                .font(.system(.caption2, design: .rounded, weight: .bold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background {
                                    Capsule().fill(Color.lanaAccent)
                                }
                        }
                    }
                    Text(verbatim: subtitle)
                        .font(.lanaSubheadline)
                        .foregroundStyle(Color.lanaSecondaryText)
                    if product.subscription?.introductoryOffer != nil {
                        Text("7-day free trial")
                            .font(.lanaCaption)
                            .foregroundStyle(Color.lanaAccent)
                    }
                }

                Spacer()

                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(isSelected ? Color.lanaAccent : Color.lanaSecondaryText)
            }
            .padding(LanaSpacing.lg)
            .background {
                RoundedRectangle(cornerRadius: LanaRadius.card, style: .continuous)
                    .fill(Color.lanaSecondaryBackground)
                    .overlay {
                        RoundedRectangle(cornerRadius: LanaRadius.card, style: .continuous)
                            .stroke(
                                isSelected ? Color.lanaAccent : Color.clear,
                                lineWidth: LanaStroke.thick
                            )
                    }
            }
        }
        .buttonStyle(.plain)
    }

    // MARK: - Actions

    private var purchaseButton: some View {
        Button {
            guard let id = selectedProductID,
                  let product = premiumManager?.products.first(where: { $0.id == id }) else { return }
            Task { await premiumManager?.purchase(product) }
        } label: {
            Group {
                if premiumManager?.purchaseInProgress == true {
                    ProgressView()
                        .tint(.white)
                } else {
                    Text("Continue")
                        .font(.lanaBodyEmphasis)
                }
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, LanaSpacing.md)
            .background {
                Capsule().fill(Color.lanaAccent)
            }
        }
        .buttonStyle(.plain)
        .disabled(selectedProductID == nil || premiumManager?.purchaseInProgress == true)
    }

    private var restoreButton: some View {
        Button {
            Task { await premiumManager?.restore() }
        } label: {
            Text("Restore purchases")
                .font(.lanaSubheadline)
                .foregroundStyle(Color.lanaSecondaryText)
        }
        .disabled(premiumManager?.purchaseInProgress == true)
    }
}
