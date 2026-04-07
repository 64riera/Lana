//
//  RootView.swift
//  Lana
//
//  Single decision point between the first-launch onboarding flow
//  and the main app. Reads `hasCompletedOnboarding` from
//  `@AppStorage`, so the moment `OnboardingViewModel.finish()`
//  flips that key the root re-renders into the real app
//  automatically — no notification, no event, no callback.
//
//  Kept as its own tiny view (instead of an `if` inside `LanaApp`)
//  so the conditional lives in the SwiftUI body and can react to
//  the `@AppStorage` changes that only work inside views.
//

import SwiftUI

struct RootView: View {
    @AppStorage(OnboardingViewModel.StorageKey.hasCompletedOnboarding)
    private var hasCompletedOnboarding: Bool = false

    var body: some View {
        Group {
            if hasCompletedOnboarding {
                TransactionsListView()
            } else {
                OnboardingFlow()
            }
        }
        .animation(LanaAnimation.smooth, value: hasCompletedOnboarding)
    }
}

#Preview {
    RootView()
}
