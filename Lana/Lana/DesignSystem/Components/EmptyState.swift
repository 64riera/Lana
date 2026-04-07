//
//  EmptyState.swift
//  Lana
//
//  Vista de estado vacío para listas y secciones que aún no tienen
//  contenido. Icono SF Symbol grande, título, mensaje opcional y CTA
//  opcional. Centrada vertical y horizontalmente.
//
//  Cada feature debe usar este componente en lugar de inventar su
//  propio empty state — consistencia visual y un solo lugar para pulir.
//

import SwiftUI

struct EmptyState: View {
    let symbol: String
    let title: String
    var message: String?
    var actionTitle: String?
    var action: (() -> Void)?

    var body: some View {
        VStack(spacing: LanaSpacing.lg) {
            Image(systemName: symbol)
                .font(.system(size: 56, weight: .regular))
                .foregroundStyle(Color.lanaAccent.opacity(0.6))
                .symbolRenderingMode(.hierarchical)

            VStack(spacing: LanaSpacing.sm) {
                Text(title)
                    .font(.lanaTitle3)
                    .foregroundStyle(Color.lanaPrimaryText)
                    .multilineTextAlignment(.center)

                if let message {
                    Text(message)
                        .font(.lanaSubheadline)
                        .foregroundStyle(Color.lanaSecondaryText)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: 280)
                }
            }

            if let actionTitle, let action {
                Button(actionTitle, action: action)
                    .buttonStyle(.lanaPrimary(fullWidth: false))
                    .padding(.top, LanaSpacing.sm)
            }
        }
        .padding(LanaSpacing.xl)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

#Preview("EmptyState — sin acción") {
    EmptyState(
        symbol: "tray",
        title: "Sin transacciones",
        message: "Cuando registres tu primer movimiento aparecerá aquí."
    )
    .background(Color.lanaBackground)
}

#Preview("EmptyState — con CTA") {
    EmptyState(
        symbol: "target",
        title: "Sin metas todavía",
        message: "Crea tu primera meta de ahorro para empezar a visualizar tu progreso.",
        actionTitle: "Crear meta",
        action: {}
    )
    .background(Color.lanaBackground)
}
