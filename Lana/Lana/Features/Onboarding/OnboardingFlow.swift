//
//  OnboardingFlow.swift
//  Lana
//
//  Container view for the first-launch onboarding. Owns a single
//  `OnboardingViewModel` and renders the step view that matches the
//  current state. Step transitions cross-fade so the flow feels like
//  one cohesive screen rather than a navigation stack.
//
//  This view replaces `ContentView` on first launch via the root
//  switch in `LanaApp`. It commits its result by setting
//  `hasCompletedOnboarding`, which causes the root to re-render
//  the main app automatically.
//

import SwiftUI

struct OnboardingFlow: View {
    @Environment(\.repositories) private var repositories
    @State private var viewModel = OnboardingViewModel()

    var body: some View {
        ZStack {
            Color.lanaBackground.ignoresSafeArea()

            // Single switch on `step` keeps each step view independent
            // and lets SwiftUI animate the swap with a transition.
            Group {
                switch viewModel.step {
                case .welcome:
                    OnboardingSlidesView(viewModel: viewModel)
                case .currency:
                    OnboardingCurrencyView(viewModel: viewModel)
                case .firstAccount:
                    OnboardingFirstAccountView(viewModel: viewModel) {
                        await finish()
                    }
                }
            }
            .transition(.opacity.combined(with: .move(edge: .trailing)))
            .animation(LanaAnimation.smooth, value: viewModel.step)
        }
    }

    private func finish() async {
        guard let repositories else { return }
        await viewModel.finish(repositories: repositories)
    }
}

#Preview {
    OnboardingFlow()
}
