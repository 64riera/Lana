//
//  CurrencyFormatter.swift
//  Lana
//
//  Formateo de montos. Configurable por código de moneda (ISO 4217)
//  y locale. Internamente usa `Decimal.formatted(.currency(code:))`
//  que es la forma moderna y `Sendable` (no `NumberFormatter`).
//
//  Por qué `Decimal` y no `Double`:
//   - Las cifras monetarias deben ser exactas. `Double` introduce
//     errores de punto flotante (0.1 + 0.2 != 0.3) que se acumulan
//     en sumas grandes y producen totales incorrectos. `Decimal`
//     mantiene precisión arbitraria.
//   - Todos los modelos de SwiftData usarán `Decimal` para `amount`.
//

import Foundation

struct CurrencyFormatter: Sendable, Equatable, Hashable {
    /// ISO 4217 (MXN, USD, EUR, ...).
    let currencyCode: String

    /// Locale para separadores, símbolos y orden.
    let locale: Locale

    init(currencyCode: String, locale: Locale) {
        self.currencyCode = currencyCode
        self.locale = locale
    }

    // MARK: - Formato estándar

    /// Formato completo con dos decimales: "$1,234.56" / "$1,234.56 MXN".
    func string(from amount: Decimal) -> String {
        amount.formatted(
            .currency(code: currencyCode)
                .locale(locale)
        )
    }

    /// Conveniencia para `Double`. Internamente convierte a `Decimal`.
    func string(from amount: Double) -> String {
        string(from: Decimal(amount))
    }

    // MARK: - Formato compacto (sin decimales si es entero)

    /// Igual que `string(from:)` pero omite `.00` cuando el monto es entero.
    /// Útil para hero numbers en el dashboard.
    func compactString(from amount: Decimal) -> String {
        amount.formatted(
            .currency(code: currencyCode)
                .locale(locale)
                .precision(.fractionLength(amount.hasFractionalPart ? 2 : 0))
        )
    }

    // MARK: - Modo "ocultar montos" (Fase 12)

    /// Reemplaza los dígitos por `•` manteniendo el símbolo de moneda.
    /// `redacted("$1,234.56")` → `"$•••••"`.
    func redactedString(from amount: Decimal) -> String {
        let formatted = string(from: amount)
        let redacted = formatted.map { char -> Character in
            char.isNumber ? "•" : char
        }
        return String(redacted)
    }

    // MARK: - Defaults predefinidos

    /// Default para usuarios mexicanos. Es la moneda principal del MVP.
    static let mxn = CurrencyFormatter(
        currencyCode: "MXN",
        locale: Locale(identifier: "es_MX")
    )

    static let usd = CurrencyFormatter(
        currencyCode: "USD",
        locale: Locale(identifier: "en_US")
    )

    static let eur = CurrencyFormatter(
        currencyCode: "EUR",
        locale: Locale(identifier: "es_ES")
    )
}

// MARK: - Helpers de Decimal

extension Decimal {
    /// `true` si el número tiene parte decimal distinta de cero.
    var hasFractionalPart: Bool {
        var value = self
        var truncated = Decimal()
        NSDecimalRound(&truncated, &value, 0, .down)
        return self != truncated
    }
}
