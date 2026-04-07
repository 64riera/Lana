//
//  CurrencyRate.swift
//  Lana
//
//  Cached exchange rate between two ISO 4217 currencies. Populated by
//  the `CurrencyRateFetcher` (post-MVP) and consumed when displaying
//  multi-currency totals.
//
//  One row represents `1 base = rate quote` at `fetchedAt`. The
//  fetcher refreshes rows whose `fetchedAt` is older than its TTL.
//

import Foundation
import SwiftData

@Model
final class CurrencyRate {
    var id: UUID = UUID()
    /// ISO 4217 of the base currency (the "1" side).
    var baseCurrencyCode: String = "USD"
    /// ISO 4217 of the quote currency (the "rate" side).
    var quoteCurrencyCode: String = "MXN"
    /// How many `quote` units one `base` unit buys.
    var rate: Decimal = 1
    var fetchedAt: Date = Date()

    init(
        id: UUID = UUID(),
        baseCurrencyCode: String,
        quoteCurrencyCode: String,
        rate: Decimal,
        fetchedAt: Date = Date()
    ) {
        self.id = id
        self.baseCurrencyCode = baseCurrencyCode
        self.quoteCurrencyCode = quoteCurrencyCode
        self.rate = rate
        self.fetchedAt = fetchedAt
    }
}
