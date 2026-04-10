//
//  ErrorState.swift
//  Lana
//
//  Full-screen error view, parallel to `EmptyState` and `LoadingView`.
//  Shows an error icon, a title, an optional message, and an optional
//  retry button. Used when a data load or network operation fails.
//

import SwiftUI

struct ErrorState: View {
    let title: LocalizedStringKey
    var message: String? = nil
    var retryAction: (() -> Void)? = nil

    var body: some View {
        VStack(spacing: LanaSpacing.lg) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 48, weight: .regular))
                .foregroundStyle(Color.lanaWarning)
                .symbolRenderingMode(.hierarchical)

            VStack(spacing: LanaSpacing.sm) {
                Text(title)
                    .font(.lanaTitle3)
                    .foregroundStyle(Color.lanaPrimaryText)
                    .multilineTextAlignment(.center)

                if let message {
                    Text(verbatim: message)
                        .font(.lanaSubheadline)
                        .foregroundStyle(Color.lanaSecondaryText)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: 280)
                }
            }

            if let retryAction {
                Button("Try again", action: retryAction)
                    .buttonStyle(.lanaPrimary(fullWidth: false))
                    .padding(.top, LanaSpacing.sm)
            }
        }
        .padding(LanaSpacing.xl)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(title))
    }
}

#Preview("ErrorState") {
    ErrorState(
        title: "Something went wrong",
        message: "Could not load your transactions.",
        retryAction: {}
    )
    .background(Color.lanaBackground)
}
