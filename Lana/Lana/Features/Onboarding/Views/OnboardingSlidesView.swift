//
//  OnboardingSlidesView.swift
//  Lana
//
//  Welcome carousel: four value-prop slides shown the very first time
//  the app launches. Uses SwiftUI's paged `TabView` for the swipe
//  gesture and the system page indicator.
//
//  Copy is intentionally short. The plan-doc positions Lana against
//  Linear-style minimalism — slides should sell the product in one
//  glance, not overwhelm with feature lists.
//

import SwiftUI

struct OnboardingSlidesView: View {
    @Bindable var viewModel: OnboardingViewModel
    @State private var currentSlide: Int = 0

    private struct Slide: Identifiable {
        let id: Int
        let symbol: String
        let title: LocalizedStringKey
        let body: LocalizedStringKey
    }

    private let slides: [Slide] = [
        Slide(
            id: 0,
            symbol: "wallet.pass.fill",
            title: "Track every peso",
            body: "Capture every income and expense in seconds. No spreadsheets, no friction."
        ),
        Slide(
            id: 1,
            symbol: "chart.pie.fill",
            title: "Budget with intent",
            body: "Set monthly limits per category and see at a glance where your money is going."
        ),
        Slide(
            id: 2,
            symbol: "target",
            title: "Reach your goals",
            body: "Save for a trip, an emergency fund, or paying off a card. Track progress every day."
        ),
        Slide(
            id: 3,
            symbol: "lock.shield.fill",
            title: "Yours, private by default",
            body: "Your data lives on your device. Sync across devices is opt-in and end-to-end."
        ),
    ]

    var body: some View {
        VStack(spacing: LanaSpacing.xl) {
            TabView(selection: $currentSlide) {
                ForEach(slides) { slide in
                    slideView(slide)
                        .tag(slide.id)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .always))
            .indexViewStyle(.page(backgroundDisplayMode: .always))

            Button(continueLabel) {
                if currentSlide < slides.count - 1 {
                    withAnimation(LanaAnimation.smooth) {
                        currentSlide += 1
                    }
                } else {
                    viewModel.advance()
                }
            }
            .buttonStyle(.lanaPrimary)
            .padding(.horizontal, LanaSpacing.xl)
            .padding(.bottom, LanaSpacing.xl)
        }
    }

    private var continueLabel: LocalizedStringKey {
        currentSlide < slides.count - 1 ? "Continue" : "Get started"
    }

    private func slideView(_ slide: Slide) -> some View {
        VStack(spacing: LanaSpacing.xl) {
            Spacer(minLength: 0)

            Image(systemName: slide.symbol)
                .font(.system(size: 96, weight: .regular))
                .foregroundStyle(Color.lanaAccent)
                .symbolRenderingMode(.hierarchical)
                .opacity(LanaOpacity.symbolHero)

            VStack(spacing: LanaSpacing.md) {
                Text(slide.title)
                    .font(.lanaTitle)
                    .foregroundStyle(Color.lanaPrimaryText)
                    .multilineTextAlignment(.center)

                Text(slide.body)
                    .font(.lanaBody)
                    .foregroundStyle(Color.lanaSecondaryText)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, LanaSpacing.xl)
            }

            Spacer(minLength: 0)
        }
        .padding(LanaSpacing.lg)
    }
}

#Preview {
    OnboardingSlidesView(viewModel: OnboardingViewModel())
        .background(Color.lanaBackground)
}
