//
//  RootView.swift
//  Lana
//
//  Single decision point between first-launch onboarding, the locked
//  state, and the main app. Reads `hasCompletedOnboarding` from
//  `@AppStorage` and `isLocked` from `AppLockManager`.
//
//  Also propagates the `hideAmounts` environment value so every child
//  view can redact monetary amounts when the privacy mode is active.
//

import SwiftUI

struct RootView: View {
    @AppStorage(OnboardingViewModel.StorageKey.hasCompletedOnboarding)
    private var hasCompletedOnboarding: Bool = false

    let lockManager: AppLockManager

    var body: some View {
        Group {
            if !hasCompletedOnboarding {
                OnboardingFlow()
            } else if lockManager.isLocked {
                LockScreenView(lockManager: lockManager)
            } else {
                MainTabView(lockManager: lockManager)
            }
        }
        .lanaAnimation(LanaAnimation.smooth, value: hasCompletedOnboarding)
        .lanaAnimation(LanaAnimation.smooth, value: lockManager.isLocked)
        .environment(\.hideAmounts, lockManager.hideAmounts)
    }
}
