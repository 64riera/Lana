//
//  Typography.swift
//  Lana
//
//  Sistema tipográfico. Todos los estilos son **Dynamic Type aware**:
//  usan `Font.system(_:design:weight:)` con un text style base, así
//  que escalan automáticamente con la preferencia de tamaño del usuario.
//
//  Convención:
//   - `lanaDisplay` / `lanaTitle*` / `lanaHeadline` → encabezados (rounded).
//   - `lanaBody*` / `lanaCallout` / `lanaSubheadline` → cuerpo (default).
//   - `lanaFootnote` / `lanaCaption*` → metadatos, helpers.
//   - `lanaAmount*` → números monetarios. Siempre `monospacedDigit()`
//     para que las columnas de cifras queden alineadas perfectas.
//

import SwiftUI

extension Font {
    // MARK: - Encabezados (rounded, expresivos)

    static let lanaDisplay = Font.system(.largeTitle, design: .rounded, weight: .bold)
    static let lanaTitle = Font.system(.title, design: .rounded, weight: .bold)
    static let lanaTitle2 = Font.system(.title2, design: .rounded, weight: .semibold)
    static let lanaTitle3 = Font.system(.title3, design: .rounded, weight: .semibold)
    static let lanaHeadline = Font.system(.headline, design: .default, weight: .semibold)

    // MARK: - Cuerpo

    static let lanaBody = Font.system(.body, design: .default, weight: .regular)
    static let lanaBodyEmphasis = Font.system(.body, design: .default, weight: .medium)
    static let lanaCallout = Font.system(.callout, design: .default, weight: .regular)
    static let lanaSubheadline = Font.system(.subheadline, design: .default, weight: .regular)
    static let lanaSubheadlineEmphasis = Font.system(.subheadline, design: .default, weight: .semibold)

    // MARK: - Detalles

    static let lanaFootnote = Font.system(.footnote, design: .default, weight: .regular)
    static let lanaCaption = Font.system(.caption, design: .default, weight: .regular)
    static let lanaCaptionEmphasis = Font.system(.caption, design: .default, weight: .semibold)
    static let lanaCaption2 = Font.system(.caption2, design: .default, weight: .regular)

    // MARK: - Montos (números monetarios)

    /// Hero del dashboard: balance total.
    static let lanaAmountHero = Font.system(.largeTitle, design: .rounded, weight: .bold)
        .monospacedDigit()

    /// Tarjetas grandes: gasto del mes, ingreso del mes.
    static let lanaAmountLarge = Font.system(.title, design: .rounded, weight: .semibold)
        .monospacedDigit()

    /// Filas de transacciones, cards medianas.
    static let lanaAmountMedium = Font.system(.title3, design: .rounded, weight: .semibold)
        .monospacedDigit()

    /// Inline en texto y filas compactas.
    static let lanaAmountSmall = Font.system(.body, design: .rounded, weight: .medium)
        .monospacedDigit()
}
