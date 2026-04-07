//
//  SectionHeader.swift
//  Lana
//
//  Encabezado de sección. Texto en mayúsculas pequeñas, color
//  secundario. Acción opcional a la derecha (típicamente "Ver todo").
//

import SwiftUI

struct SectionHeader: View {
    let title: String
    var actionTitle: String?
    var action: (() -> Void)?

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title.uppercased())
                .font(.lanaCaptionEmphasis)
                .foregroundStyle(Color.lanaSecondaryText)
                .tracking(0.5)

            Spacer()

            if let actionTitle, let action {
                Button(actionTitle, action: action)
                    .font(.lanaCaptionEmphasis)
                    .foregroundStyle(Color.lanaAccent)
            }
        }
        .padding(.horizontal, LanaSpacing.lg)
        .padding(.vertical, LanaSpacing.sm)
    }
}

#Preview("SectionHeader") {
    VStack(alignment: .leading, spacing: 0) {
        SectionHeader(title: "Hoy")
        SectionHeader(title: "Cuentas", actionTitle: "Ver todas", action: {})
    }
    .background(Color.lanaBackground)
}
