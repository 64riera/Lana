//
//  Card.swift
//  Lana
//
//  Container with generous padding, rounded corners and a subtle shadow.
//  It is the basic composition unit for the dashboard and several lists.
//
//  Two ways to use it:
//
//      Card {                              // as a wrapper view
//          Text("Hello")
//      }
//
//      Text("Hello")                       // as a modifier
//          .lanaCard()
//
//  Both produce the same visual result; pick whichever reads better at
//  the call site.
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
    /// Applies the Card surface style to any view. Padding is left to
    /// the caller (this modifier does not add it).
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
                    Text("Total balance")
                        .font(.lanaSubheadline)
                        .foregroundStyle(Color.lanaSecondaryText)
                    Text("$12,345.67")
                        .font(.lanaAmountHero)
                }
            }

            Card {
                HStack {
                    Text("A simpler card")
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
