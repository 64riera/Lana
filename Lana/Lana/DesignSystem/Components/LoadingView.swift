//
//  LoadingView.swift
//  Lana
//
//  Centered spinner with an optional message. Use for initial loading
//  states (CloudKit sync, transaction import).
//
//  For short in-button actions, prefer rendering the `ProgressView`
//  inline as the button label rather than this full-screen view.
//

import SwiftUI

struct LoadingView: View {
    private let messageText: Text?

    // MARK: - Canonical init

    init(message: Text? = nil) {
        self.messageText = message
    }

    var body: some View {
        VStack(spacing: LanaSpacing.md) {
            ProgressView()
                .controlSize(.large)
                .tint(Color.lanaAccent)

            if let messageText {
                messageText
                    .font(.lanaSubheadline)
                    .foregroundStyle(Color.lanaSecondaryText)
                    .multilineTextAlignment(.center)
            }
        }
        .padding(LanaSpacing.xl)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text("Loading"))
    }
}

// MARK: - Localized convenience init

extension LoadingView {
    init(message: LocalizedStringKey) {
        self.init(message: Text(message))
    }
}

// MARK: - Verbatim convenience init

extension LoadingView {
    init<S: StringProtocol>(verbatim message: S) {
        self.init(message: Text(message))
    }
}

#Preview("Loading") {
    LoadingView(message: "Syncing…")
        .background(Color.lanaBackground)
}
