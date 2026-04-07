//
//  ListRow.swift
//  Lana
//
//  Fila estándar de lista: leading icon (opcional), título, subtítulo
//  (opcional), trailing accessory (opcional). La fila completa es el
//  área de toque, sin chrome de NavigationLink — eso lo decide el caller.
//
//  Pensada para componer listas de transacciones, cuentas, categorías,
//  metas, etc. Layout consistente en todos los flujos.
//

import SwiftUI

struct ListRow<Leading: View, Trailing: View>: View {
    let title: String
    var subtitle: String?
    @ViewBuilder let leading: () -> Leading
    @ViewBuilder let trailing: () -> Trailing

    var body: some View {
        HStack(spacing: LanaSpacing.md) {
            leading()

            VStack(alignment: .leading, spacing: LanaSpacing.xxs) {
                Text(title)
                    .font(.lanaBodyEmphasis)
                    .foregroundStyle(Color.lanaPrimaryText)
                    .lineLimit(1)

                if let subtitle {
                    Text(subtitle)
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

// MARK: - Convenience inits

extension ListRow where Leading == EmptyView {
    init(
        title: String,
        subtitle: String? = nil,
        @ViewBuilder trailing: @escaping () -> Trailing
    ) {
        self.title = title
        self.subtitle = subtitle
        self.leading = { EmptyView() }
        self.trailing = trailing
    }
}

extension ListRow where Leading == EmptyView, Trailing == EmptyView {
    init(title: String, subtitle: String? = nil) {
        self.title = title
        self.subtitle = subtitle
        self.leading = { EmptyView() }
        self.trailing = { EmptyView() }
    }
}

#Preview("ListRow") {
    VStack(spacing: 0) {
        ListRow(title: "Starbucks", subtitle: "Hoy · Café") {
            CategoryIcon(symbol: "cup.and.saucer.fill", tint: .brown)
        } trailing: {
            AmountText(amount: -85, kind: .expense, formatter: .mxn, size: .small)
        }

        Divider().padding(.leading, 56)

        ListRow(title: "Sueldo", subtitle: "Hoy · Trabajo") {
            CategoryIcon(symbol: "banknote.fill", tint: .green)
        } trailing: {
            AmountText(amount: 25_000, kind: .income, formatter: .mxn, size: .small)
        }

        Divider().padding(.leading, 56)

        ListRow(title: "Solo título")

        Divider().padding(.leading, 56)

        ListRow(title: "Sin icono", subtitle: "Pero con chevron") {
            Image(systemName: "chevron.right")
                .foregroundStyle(Color.lanaTertiaryText)
                .font(.lanaCaption)
        }
    }
    .padding(LanaSpacing.lg)
    .background(Color.lanaSecondaryBackground)
}
