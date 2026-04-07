//
//  CurrencyFormatter.swift
//  Lana
//
//  Money formatting. Configurable per ISO 4217 currency code and locale.
//  Internally uses `Decimal.formatted(.currency(code:))`, which is the
//  modern and `Sendable` path (we deliberately avoid `NumberFormatter`,
//  which is not Sendable).
//
//  Why `Decimal` and not `Double`:
//   - Monetary amounts must be exact. `Double` introduces floating-point
//     errors (0.1 + 0.2 != 0.3) that accumulate across large sums and
//     produce incorrect totals. `Decimal` keeps arbitrary precision.
//   - Every SwiftData model will use `Decimal` for `amount`.
//

import Foundation

struct CurrencyFormatter: Sendable, Equatable, Hashable {
    /// ISO 4217 (MXN, USD, EUR, ...).
    let currencyCode: String

    /// Locale used for separators, symbols and ordering.
    let locale: Locale

    init(currencyCode: String, locale: Locale) {
        self.currencyCode = currencyCode
        self.locale = locale
    }

    // MARK: - Standard format

    /// Full format with two fraction digits: "$1,234.56" / "$1,234.56 MXN".
    func string(from amount: Decimal) -> String {
        amount.formatted(
            .currency(code: currencyCode)
                .locale(locale)
        )
    }

    /// Convenience for `Double`. Internally converts to `Decimal`.
    func string(from amount: Double) -> String {
        string(from: Decimal(amount))
    }

    // MARK: - Compact format (skips decimals when whole)

    /// Same as `string(from:)` but omits `.00` when the amount is whole.
    /// Useful for hero numbers in the dashboard.
    func compactString(from amount: Decimal) -> String {
        amount.formatted(
            .currency(code: currencyCode)
                .locale(locale)
                .precision(.fractionLength(amount.hasFractionalPart ? 2 : 0))
        )
    }

    // MARK: - "Hide amounts" mode (Fase 12)

    /// Replaces digits with `•` while keeping the currency symbol.
    /// `redacted("$1,234.56")` → `"$•••••"`.
    func redactedString(from amount: Decimal) -> String {
        let formatted = string(from: amount)
        let redacted = formatted.map { char -> Character in
            char.isNumber ? "•" : char
        }
        return String(redacted)
    }

    // MARK: - Predefined defaults

    /// Default for Mexican users. The MVP's primary currency.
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

    /// Resolves to the device's current locale and that locale's
    /// preferred currency code. Use this for "follow system" formatting
    /// until the user picks an explicit currency in Settings.
    static var current: CurrencyFormatter {
        let locale = Locale.current
        let code = locale.currency?.identifier ?? "USD"
        return CurrencyFormatter(currencyCode: code, locale: locale)
    }
}

// MARK: - Decimal helpers

extension Decimal {
    /// `true` if the number has a non-zero fractional part.
    var hasFractionalPart: Bool {
        var value = self
        var truncated = Decimal()
        NSDecimalRound(&truncated, &value, 0, .down)
        return self != truncated
    }
}
