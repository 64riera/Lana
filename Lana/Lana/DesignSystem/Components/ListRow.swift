//
//  ListRow.swift
//  Lana
//
//  Standard list row: optional leading icon, title, optional subtitle,
//  optional trailing accessory. The whole row is the tap target; chrome
//  like `NavigationLink` is up to the caller.
//
//  Designed to compose lists of transactions, accounts, categories,
//  goals, etc. Consistent layout across every flow.
//
//  Localization:
//  The title and subtitle accept either a `LocalizedStringKey` (for
//  static UI labels — auto-localized via the String Catalog) or any
//  `StringProtocol` (for dynamic data such as a merchant name or a
//  user-typed account label, which must NOT be localized). Swift's
//  overload resolution picks the right init automatically: a string
//  literal at the call site resolves to `LocalizedStringKey`, while a
//  `String` variable resolves to the `StringProtocol` overload. This
//  mirrors how SwiftUI's own `Text` initializers work.
//

import SwiftUI

struct ListRow<Leading: View, Trailing: View>: View {
    private let titleText: Text
    private let subtitleText: Text?
    private let leading: () -> Leading
    private let trailing: () -> Trailing

    // MARK: - Canonical init (caller builds Text directly)

    init(
        title: Text,
        subtitle: Text? = nil,
        @ViewBuilder leading: @escaping () -> Leading,
        @ViewBuilder trailing: @escaping () -> Trailing
    ) {
        self.titleText = title
        self.subtitleText = subtitle
        self.leading = leading
        self.trailing = trailing
    }

    var body: some View {
        HStack(spacing: LanaSpacing.md) {
            leading()

            VStack(alignment: .leading, spacing: LanaSpacing.xxs) {
                titleText
                    .font(.lanaBodyEmphasis)
                    .foregroundStyle(Color.lanaPrimaryText)
                    .lineLimit(1)

                if let subtitleText {
                    subtitleText
                        .font(.lanaSubheadline)
                        .foregroundStyle(Color.lanaSecondaryText)
                        .lineLimit(1)
                }
            }

            Spacer(minLength: LanaSpacing.sm)

            trailing()
        }
        .padding(.vertical, LanaSpacing.sm)
        .contentShape(Rectangle())
    }
}

// MARK: - Localized string convenience inits
//
// These overloads accept `LocalizedStringKey` for static UI labels.
// String literals at the call site bind to this overload because the
// non-generic parameter type beats the generic `StringProtocol` one.

extension ListRow {
    init(
        _ titleKey: LocalizedStringKey,
        subtitle subtitleKey: LocalizedStringKey? = nil,
        @ViewBuilder leading: @escaping () -> Leading,
        @ViewBuilder trailing: @escaping () -> Trailing
    ) {
        self.init(
            title: Text(titleKey),
            subtitle: subtitleKey.map { Text($0) },
            leading: leading,
            trailing: trailing
        )
    }
}

extension ListRow where Leading == EmptyView {
    init(
        _ titleKey: LocalizedStringKey,
        subtitle subtitleKey: LocalizedStringKey? = nil,
        @ViewBuilder trailing: @escaping () -> Trailing
    ) {
        self.init(
            title: Text(titleKey),
            subtitle: subtitleKey.map { Text($0) },
            leading: { EmptyView() },
            trailing: trailing
        )
    }
}

extension ListRow where Leading == EmptyView, Trailing == EmptyView {
    init(_ titleKey: LocalizedStringKey, subtitle subtitleKey: LocalizedStringKey? = nil) {
        self.init(
            title: Text(titleKey),
            subtitle: subtitleKey.map { Text($0) },
            leading: { EmptyView() },
            trailing: { EmptyView() }
        )
    }
}

// MARK: - Verbatim string convenience inits
//
// For dynamic data (a merchant name, user-typed category, account
// label). The `verbatim:` argument label makes the intent explicit at
// the call site and disambiguates from the localized overloads.

extension ListRow {
    init<S: StringProtocol>(
        verbatim title: S,
        verbatimSubtitle subtitle: S? = nil,
        @ViewBuilder leading: @escaping () -> Leading,
        @ViewBuilder trailing: @escaping () -> Trailing
    ) {
        self.init(
            title: Text(title),
            subtitle: subtitle.map { Text($0) },
            leading: leading,
            trailing: trailing
        )
    }
}

extension ListRow where Leading == EmptyView {
    init<S: StringProtocol>(
        verbatim title: S,
        verbatimSubtitle subtitle: S? = nil,
        @ViewBuilder trailing: @escaping () -> Trailing
    ) {
        self.init(
            title: Text(title),
            subtitle: subtitle.map { Text($0) },
            leading: { EmptyView() },
            trailing: trailing
        )
    }
}

extension ListRow where Leading == EmptyView, Trailing == EmptyView {
    init<S: StringProtocol>(verbatim title: S, verbatimSubtitle subtitle: S? = nil) {
        self.init(
            title: Text(title),
            subtitle: subtitle.map { Text($0) },
            leading: { EmptyView() },
            trailing: { EmptyView() }
        )
    }
}

#Preview("ListRow") {
    VStack(spacing: 0) {
        // Dynamic data — merchant name comes from a transaction.
        ListRow(verbatim: "Starbucks", verbatimSubtitle: "Today · Coffee") {
            CategoryIcon(symbol: "cup.and.saucer.fill", tint: .brown)
        } trailing: {
            AmountText(amount: -85, kind: .expense, formatter: .mxn, size: .small)
        }

        Divider().padding(.leading, 56)

        ListRow(verbatim: "Salary", verbatimSubtitle: "Today · Work") {
            CategoryIcon(symbol: "banknote.fill", tint: .green)
        } trailing: {
            AmountText(amount: 25_000, kind: .income, formatter: .mxn, size: .small)
        }

        Divider().padding(.leading, 56)

        // Localized — string literal binds to LocalizedStringKey overload.
        ListRow("Title only")

        Divider().padding(.leading, 56)

        ListRow("No icon", subtitle: "But with chevron") {
            Image(systemName: "chevron.right")
                .foregroundStyle(Color.lanaTertiaryText)
                .font(.lanaCaption)
        }
    }
    .padding(LanaSpacing.lg)
    .background(Color.lanaSecondaryBackground)
}
