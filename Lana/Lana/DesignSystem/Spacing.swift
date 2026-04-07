//
//  Spacing.swift
//  Lana
//
//  Tokens de layout: espaciados, radios de borde, grosores de stroke y
//  duraciones de animación. Todo en múltiplos de 4pt según el plan.
//
//  No uses números mágicos en las vistas — siempre `LanaSpacing.lg`,
//  nunca `padding(16)`. Si necesitas un valor nuevo, agrégalo aquí
//  primero y discute si tiene sentido como parte del sistema.
//

import SwiftUI

enum LanaSpacing {
    /// 2pt — gaps mínimos entre iconos y texto pequeño.
    static let xxs: CGFloat = 2
    /// 4pt — separación entre elementos muy cercanos.
    static let xs: CGFloat = 4
    /// 8pt — gap estándar dentro de un componente.
    static let sm: CGFloat = 8
    /// 12pt — gap entre elementos relacionados.
    static let md: CGFloat = 12
    /// 16pt — padding base de cards y filas.
    static let lg: CGFloat = 16
    /// 24pt — separación entre secciones.
    static let xl: CGFloat = 24
    /// 32pt — separación generosa entre bloques.
    static let xxl: CGFloat = 32
    /// 48pt — separadores de página completa.
    static let xxxl: CGFloat = 48
}

enum LanaRadius {
    /// 6pt — chips, badges.
    static let sm: CGFloat = 6
    /// 10pt — botones secundarios, inputs.
    static let md: CGFloat = 10
    /// 14pt — botones primarios.
    static let lg: CGFloat = 14
    /// 16pt — cards (matching plan §5).
    static let card: CGFloat = 16
    /// 20pt — sheets, modales.
    static let xl: CGFloat = 20
    /// Pill/redondeado total (para tags y botones de acción rápida).
    static let pill: CGFloat = 999
}

enum LanaStroke {
    /// 0.5pt — separadores ultra finos.
    static let hairline: CGFloat = 0.5
    /// 1pt — bordes estándar.
    static let thin: CGFloat = 1
    /// 1.5pt — bordes énfasis.
    static let regular: CGFloat = 1.5
    /// 2pt — bordes activos / focus.
    static let thick: CGFloat = 2
}

enum LanaAnimation {
    /// Spring snappy para microinteracciones (toque de botón, swipe).
    static let snappy: Animation = .snappy(duration: 0.25, extraBounce: 0.05)
    /// Spring suave para transiciones de pantalla.
    static let smooth: Animation = .smooth(duration: 0.35)
    /// Para cambios sutiles (color, opacidad).
    static let subtle: Animation = .easeInOut(duration: 0.2)
}

enum LanaShadow {
    /// Sombra sutil para cards en superficie.
    static func card(colorScheme: ColorScheme) -> (color: Color, radius: CGFloat, x: CGFloat, y: CGFloat) {
        let opacity: Double = colorScheme == .dark ? 0.4 : 0.06
        return (Color.black.opacity(opacity), 12, 0, 4)
    }
}
