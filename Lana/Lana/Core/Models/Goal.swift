//
//  Goal.swift
//  Lana
//
//  A savings goal: "Buy a car: $200,000 by Dec 2027". Tracks target,
//  progress and an optional deadline.
//
//  `currentAmount` defaults to manual contributions tracked by the
//  user (the `GoalContribution` flow lives in Fase 8). When
//  `linkedAccount` is set, the UI may instead show that account's
//  current balance — keeping the model field as the manual fallback.
//

import Foundation
import SwiftData

@Model
final class Goal {
    var id: UUID = UUID()
    var name: String = ""
    var targetAmount: Decimal = 0
    var currentAmount: Decimal = 0
    var deadline: Date? = nil
    var status: GoalStatus = GoalStatus.active
    var iconSymbol: String = "target"
    var colorHex: String = "0x00B383"
    var notes: String = ""
    var createdAt: Date = Date()
    var completedAt: Date? = nil

    /// Optional linked account. When present, the UI may surface the
    /// account's balance as the goal's progress instead of the
    /// manually tracked `currentAmount`.
    var linkedAccount: Account?

    init(
        id: UUID = UUID(),
        name: String,
        targetAmount: Decimal,
        currentAmount: Decimal = 0,
        deadline: Date? = nil,
        status: GoalStatus = .active,
        iconSymbol: String = "target",
        colorHex: String = "0x00B383",
        notes: String = "",
        linkedAccount: Account? = nil,
        createdAt: Date = Date(),
        completedAt: Date? = nil
    ) {
        self.id = id
        self.name = name
        self.targetAmount = targetAmount
        self.currentAmount = currentAmount
        self.deadline = deadline
        self.status = status
        self.iconSymbol = iconSymbol
        self.colorHex = colorHex
        self.notes = notes
        self.linkedAccount = linkedAccount
        self.createdAt = createdAt
        self.completedAt = completedAt
    }
}
