//
//  EmptyState.swift
//  Lana
//
//  Empty-state view for lists and sections that have no content yet.
//  Large SF Symbol, title, optional message, optional CTA. Centered
//  vertically and horizontally.
//
//  Every feature should use this component instead of inventing its own
//  empty state — visual consistency and a single place to polish.
//
//  Localization:
//  Title, message and action title accept either `LocalizedStringKey`
//  (for static UI labels — auto-localized) or `String` via the
//  `verbatim:` initializer (for dynamic content). The `symbol`
//  parameter stays a plain `String` because it is an SF Symbol
//  identifier, not user-facing text.
//

import SwiftUI

struct EmptyState: View {
    private let symbol: String
    private let titleText: Text
    private let messageText: Text?
    private let actionTitleText: Text?
    private let action: (() -> Void)?

    // MARK: - Canonical init

    init(
        symbol: String,
        title: Text,
        message: Text? = nil,
        actionTitle: Text? = nil,
        action: (() -> Void)? = nil
    ) {
        self.symbol = symbol
        self.titleText = title
        self.messageText = message
        self.actionTitleText = actionTitle
        self.action = action
    }

    var body: some View {
        VStack(spacing: LanaSpacing.lg) {
            Image(systemName: symbol)
                .font(.system(size: 56, weight: .regular))
                .foregroundStyle(Color.lanaAccent.opacity(LanaOpacity.symbolHero))
                .symbolRenderingMode(.hierarchical)

            VStack(spacing: LanaSpacing.sm) {
                titleText
                    .font(.lanaTitle3)
                    .foregroundStyle(Color.lanaPrimaryText)
                    .multilineTextAlignment(.center)

                if let messageText {
                    messageText
                        .font(.lanaSubheadline)
                        .foregroundStyle(Color.lanaSecondaryText)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: 280)
                }
            }

            if let actionTitleText, let action {
                Button(action: action) { actionTitleText }
                    .buttonStyle(.lanaPrimary(fullWidth: false))
                    .padding(.top, LanaSpacing.sm)
            }
        }
        .padding(LanaSpacing.xl)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Localized convenience init

extension EmptyState {
    init(
        symbol: String,
        title: LocalizedStringKey,
        message: LocalizedStringKey? = nil,
        actionTitle: LocalizedStringKey? = nil,
        action: (() -> Void)? = nil
    ) {
        self.init(
            symbol: symbol,
            title: Text(title),
            message: message.map { Text($0) },
            actionTitle: actionTitle.map { Text($0) },
            action: action
        )
    }
}

// MARK: - Verbatim convenience init

extension EmptyState {
    init<S: StringProtocol>(
        symbol: String,
        verbatimTitle: S,
        verbatimMessage: S? = nil,
        verbatimActionTitle: S? = nil,
        action: (() -> Void)? = nil
    ) {
        self.init(
            symbol: symbol,
            title: Text(verbatimTitle),
            message: verbatimMessage.map { Text($0) },
            actionTitle: verbatimActionTitle.map { Text($0) },
            action: action
        )
    }
}

#Preview("EmptyState — no action") {
    EmptyState(
        symbol: "tray",
        title: "No transactions",
        message: "When you record your first movement it will show up here."
    )
    .background(Color.lanaBackground)
}

#Preview("EmptyState — with CTA") {
    EmptyState(
        symbol: "target",
        title: "No goals yet",
        message: "Create your first savings goal to start visualizing progress.",
        actionTitle: "Create goal",
        action: {}
    )
    .background(Color.lanaBackground)
}
