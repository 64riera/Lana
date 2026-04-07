//
//  Card.swift
//  Lana
//
//  Container con padding generoso, esquinas redondeadas y sombra sutil.
//  Es la unidad básica de composición del dashboard y de varias listas.
//
//  Dos formas de uso:
//
//      Card {                              // como wrapper view
//          Text("Hola")
//      }
//
//      Text("Hola")                        // como modifier
//          .lanaCard()
//
//  Ambas producen el mismo resultado visual; usa la que sea más legible
//  en cada call site.
//

import SwiftUI

struct Card<Content: View>: View {
    var padding: CGFloat = LanaSpacing.lg
    @ViewBuilder let content: () -> Content

    var body: some View {
        content()
            .padding(padding)
            .modifier(CardSurfaceModifier())
    }
}

private struct CardSurfaceModifier: ViewModifier {
    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        let shadow = LanaShadow.card(colorScheme: colorScheme)
        return content
            .background {
                RoundedRectangle(cornerRadius: LanaRadius.card, style: .continuous)
                    .fill(Color.lanaSecondaryBackground)
            }
            .clipShape(RoundedRectangle(cornerRadius: LanaRadius.card, style: .continuous))
            .shadow(
                color: shadow.color,
                radius: shadow.radius,
                x: shadow.x,
                y: shadow.y
            )
    }
}

extension View {
    /// Aplica el estilo de superficie de Card a cualquier vista.
    /// El padding queda a tu criterio (no lo agrega este modifier).
    func lanaCard(padding: CGFloat = LanaSpacing.lg) -> some View {
        self
            .padding(padding)
            .modifier(CardSurfaceModifier())
    }
}

#Preview("Card") {
    ScrollView {
        VStack(spacing: LanaSpacing.lg) {
            Card {
                VStack(alignment: .leading, spacing: LanaSpacing.sm) {
                    Text("Saldo total")
                        .font(.lanaSubheadline)
                        .foregroundStyle(Color.lanaSecondaryText)
                    Text("$12,345.67")
                        .font(.lanaAmountHero)
                }
            }

            Card {
                HStack {
                    Text("Una card más simple")
                        .font(.lanaBody)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .foregroundStyle(Color.lanaTertiaryText)
                }
            }
        }
        .padding(LanaSpacing.lg)
    }
    .background(Color.lanaBackground)
}
