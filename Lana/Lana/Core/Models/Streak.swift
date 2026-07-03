//
//  Streak.swift
//  Lana
//
//  Single-row model that tracks the user's consecutive-day logging
//  streak. There is exactly one Streak row per device — StreakService
//  fetches or creates it on first access.
//
//  A "streak day" is any calendar day on which the user saved at least
//  one transaction. Backdated entries count (the transaction's date is
//  used, not the wall-clock save time), so forgetting to log yesterday
//  and entering it today still preserves the streak.
//

import Foundation
import SwiftData

@Model
final class Streak {
    var id: UUID = UUID()

    /// Current consecutive-day count.
    var currentCount: Int = 0

    /// All-time best streak length.
    var longestCount: Int = 0

    /// Calendar date (start of day, local) of the most recent
    /// streak-qualifying action.
    var lastActiveDate: Date? = nil

    /// Calendar date the current streak began.
    var streakStartDate: Date? = nil

    /// Lifetime count of distinct days with at least one transaction.
    var totalActiveDays: Int = 0

    var updatedAt: Date = Date()

    init(
        id: UUID = UUID(),
        currentCount: Int = 0,
        longestCount: Int = 0,
        lastActiveDate: Date? = nil,
        streakStartDate: Date? = nil,
        totalActiveDays: Int = 0,
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.currentCount = currentCount
        self.longestCount = longestCount
        self.lastActiveDate = lastActiveDate
        self.streakStartDate = streakStartDate
        self.totalActiveDays = totalActiveDays
        self.updatedAt = updatedAt
    }
}
