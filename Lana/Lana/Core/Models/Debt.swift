//
//  Debt.swift
//  Lana
//
//  A loan, credit card balance, or any other recurring liability the
//  user wants to track and pay down. Stores principal, current
//  balance, interest rate and minimum payment so the debts module
//  (Fase 11) can compute payoff schedules and the snowball/avalanche
//  strategies defined in `DebtStrategy`.
//

import Foundation
import SwiftData

@Model
final class Debt {
    var id: UUID = UUID()
    var name: String = ""
    var principal: Decimal = 0
    var currentBalance: Decimal = 0
    /// Annual interest rate as a decimal: `0.18` for 18% APR.
    var annualInterestRate: Decimal = 0
    var minimumPayment: Decimal = 0
    /// Day of the month the payment is due, 1-31. Used to derive due
    /// dates and to schedule notification reminders.
    var dueDayOfMonth: Int = 1
    var strategy: DebtStrategy = DebtStrategy.snowball
    var notes: String = ""
    var createdAt: Date = Date()
    var paidOffAt: Date? = nil

    /// Optional linked credit-card or loan account so the debt's
    /// balance and the account's balance can stay in sync.
    var linkedAccount: Account?

    init(
        id: UUID = UUID(),
        name: String,
        principal: Decimal,
        currentBalance: Decimal,
        annualInterestRate: Decimal = 0,
        minimumPayment: Decimal = 0,
        dueDayOfMonth: Int = 1,
        strategy: DebtStrategy = .snowball,
        notes: String = "",
        linkedAccount: Account? = nil,
        createdAt: Date = Date(),
        paidOffAt: Date? = nil
    ) {
        self.id = id
        self.name = name
        self.principal = principal
        self.currentBalance = currentBalance
        self.annualInterestRate = annualInterestRate
        self.minimumPayment = minimumPayment
        self.dueDayOfMonth = dueDayOfMonth
        self.strategy = strategy
        self.notes = notes
        self.linkedAccount = linkedAccount
        self.createdAt = createdAt
        self.paidOffAt = paidOffAt
    }
}
