//
//  SectionHeader.swift
//  Lana
//
//  Section heading. Small uppercase text in the secondary color.
//  Optional trailing action (typically "See all").
//
//  Localization:
//  Title and action title accept either `LocalizedStringKey` (static
//  labels — auto-localized) or any `StringProtocol` via the `verbatim:`
//  initializer (dynamic data).
//
//  The visual transformation to uppercase happens via SwiftUI's
//  `textCase(.uppercase)` modifier so it stays correct under any
//  language with non-Latin uppercasing rules.
//

import SwiftUI

struct SectionHeader: View {
    private let titleText: Text
    private let actionTitleText: Text?
    private let action: (() -> Void)?

    // MARK: - Canonical init

    init(
        title: Text,
        actionTitle: Text? = nil,
        action: (() -> Void)? = nil
    ) {
        self.titleText = title
        self.actionTitleText = actionTitle
        self.action = action
    }

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            titleText
                .font(.lanaCaptionEmphasis)
                .foregroundStyle(Color.lanaSecondaryText)
                .textCase(.uppercase)
                .tracking(0.5)

            Spacer()

            if let actionTitleText, let action {
                Button(action: action) { actionTitleText }
                    .font(.lanaCaptionEmphasis)
                    .foregroundStyle(Color.lanaAccent)
            }
        }
        .padding(.horizontal, LanaSpacing.lg)
        .padding(.vertical, LanaSpacing.sm)
    }
}

// MARK: - Localized convenience init

extension SectionHeader {
    init(
        _ titleKey: LocalizedStringKey,
        actionTitle: LocalizedStringKey? = nil,
        action: (() -> Void)? = nil
    ) {
        self.init(
            title: Text(titleKey),
            actionTitle: actionTitle.map { Text($0) },
            action: action
        )
    }
}

// MARK: - Verbatim convenience init

extension SectionHeader {
    init<S: StringProtocol>(
        verbatim title: S,
        verbatimActionTitle actionTitle: S? = nil,
        action: (() -> Void)? = nil
    ) {
        self.init(
            title: Text(title),
            actionTitle: actionTitle.map { Text($0) },
            action: action
        )
    }
}

#Preview("SectionHeader") {
    VStack(alignment: .leading, spacing: 0) {
        SectionHeader("Today")
        SectionHeader("Accounts", actionTitle: "See all", action: {})
    }
    .background(Color.lanaBackground)
}
