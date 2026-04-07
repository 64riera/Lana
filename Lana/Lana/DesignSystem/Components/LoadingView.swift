//
//  LoadingView.swift
//  Lana
//
//  Spinner centrado con mensaje opcional. Usar para estados de carga
//  iniciales (sync con CloudKit, importación de transacciones).
//
//  Para acciones cortas dentro de un botón, prefiere mostrar el
//  ProgressView inline en lugar del label del botón.
//

import SwiftUI

struct LoadingView: View {
    var message: String?

    var body: some View {
        VStack(spacing: LanaSpacing.md) {
            ProgressView()
                .controlSize(.large)
                .tint(Color.lanaAccent)

            if let message {
                Text(message)
                    .font(.lanaSubheadline)
                    .foregroundStyle(Color.lanaSecondaryText)
                    .multilineTextAlignment(.center)
            }
        }
        .padding(LanaSpacing.xl)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

#Preview("Loading") {
    LoadingView(message: "Sincronizando…")
        .background(Color.lanaBackground)
}
