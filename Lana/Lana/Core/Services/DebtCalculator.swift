//
//  DebtCalculator.swift
//  Lana
//
//  Pure functions for debt payoff math: amortization schedules,
//  snowball vs avalanche ordering, and the "pay X to be debt-free
//  in N months" inverse calculation. No side effects.
//

import Foundation

enum DebtCalculator {
    // MARK: - Progress snapshot

    struct Progress {
        /// How much of the original principal has been paid off (0–1).
        let fraction: Double
        /// Amount already paid down.
        let paidDown: Decimal
        /// Interest accrued per month at the current balance.
        let monthlyInterest: Decimal
        /// Estimated months to pay off at minimum payment.
        let monthsToPayoff: Int?
        /// Total interest paid over the life of the debt at minimum payment.
        let totalInterest: Decimal?
    }

    static func progress(for debt: Debt) -> Progress {
        guard debt.principal > 0 else {
            return Progress(
                fraction: 1, paidDown: 0,
                monthlyInterest: 0, monthsToPayoff: 0, totalInterest: 0
            )
        }
        let paidDown = debt.principal - debt.currentBalance
        let fraction = NSDecimalNumber(decimal: paidDown / debt.principal).doubleValue
        let monthlyRate = debt.annualInterestRate / 12
        let monthlyInterest = debt.currentBalance * monthlyRate

        let schedule = amortize(
            balance: debt.currentBalance,
            annualRate: debt.annualInterestRate,
            monthlyPayment: debt.minimumPayment
        )

        return Progress(
            fraction: max(min(fraction, 1), 0),
            paidDown: paidDown,
            monthlyInterest: monthlyInterest,
            monthsToPayoff: schedule?.months,
            totalInterest: schedule?.totalInterest
        )
    }

    // MARK: - Amortization

    struct AmortizationResult {
        let months: Int
        let totalInterest: Decimal
    }

    /// Computes how many months until `balance` reaches zero, given a
    /// fixed `monthlyPayment` and `annualRate`. Returns nil if the
    /// payment doesn't cover interest (infinite payoff).
    static func amortize(
        balance: Decimal,
        annualRate: Decimal,
        monthlyPayment: Decimal
    ) -> AmortizationResult? {
        guard balance > 0, monthlyPayment > 0 else {
            if balance <= 0 { return AmortizationResult(months: 0, totalInterest: 0) }
            return nil
        }
        let monthlyRate = annualRate / 12
        // If payment doesn't exceed monthly interest, debt never pays off.
        let firstInterest = balance * monthlyRate
        if monthlyPayment <= firstInterest && annualRate > 0 {
            return nil
        }

        var remaining = balance
        var months = 0
        var totalInterest: Decimal = 0
        let cap = 600 // 50 years safety cap

        while remaining > 0 && months < cap {
            let interest = remaining * monthlyRate
            totalInterest += interest
            let principal = monthlyPayment - interest
            remaining -= principal
            months += 1
            if remaining < 0 { remaining = 0 }
        }

        return AmortizationResult(months: months, totalInterest: totalInterest)
    }

    // MARK: - Target payoff calculator

    /// Monthly payment needed to pay off `balance` in `targetMonths`.
    /// Uses the standard annuity formula. Returns nil if inputs are invalid.
    static func paymentForTarget(
        balance: Decimal,
        annualRate: Decimal,
        targetMonths: Int
    ) -> Decimal? {
        guard balance > 0, targetMonths > 0 else { return nil }
        if annualRate == 0 {
            return balance / Decimal(targetMonths)
        }
        // P = B * r / (1 - (1+r)^(-n))
        let r = NSDecimalNumber(decimal: annualRate / 12).doubleValue
        let n = Double(targetMonths)
        let b = NSDecimalNumber(decimal: balance).doubleValue
        let payment = b * r / (1 - pow(1 + r, -n))
        guard payment.isFinite, payment > 0 else { return nil }
        // Round up to nearest cent.
        var result = Decimal(payment)
        var rounded = Decimal()
        NSDecimalRound(&rounded, &result, 2, .up)
        return rounded
    }

    // MARK: - Strategy ordering

    /// Returns debts ordered by the snowball strategy: smallest
    /// balance first, then by interest rate descending as tiebreaker.
    static func snowballOrder(_ debts: [Debt]) -> [Debt] {
        debts.sorted { lhs, rhs in
            if lhs.currentBalance != rhs.currentBalance {
                return lhs.currentBalance < rhs.currentBalance
            }
            return lhs.annualInterestRate > rhs.annualInterestRate
        }
    }

    /// Returns debts ordered by the avalanche strategy: highest
    /// interest rate first, then by balance ascending as tiebreaker.
    static func avalancheOrder(_ debts: [Debt]) -> [Debt] {
        debts.sorted { lhs, rhs in
            if lhs.annualInterestRate != rhs.annualInterestRate {
                return lhs.annualInterestRate > rhs.annualInterestRate
            }
            return lhs.currentBalance < rhs.currentBalance
        }
    }

    // MARK: - Summary

    struct DebtSummary {
        let totalBalance: Decimal
        let totalMinimumPayment: Decimal
        let totalMonthlyInterest: Decimal
        let debtCount: Int
    }

    static func summary(for debts: [Debt]) -> DebtSummary {
        var totalBalance: Decimal = 0
        var totalMinPayment: Decimal = 0
        var totalMonthlyInterest: Decimal = 0
        for debt in debts {
            totalBalance += debt.currentBalance
            totalMinPayment += debt.minimumPayment
            let monthlyRate = debt.annualInterestRate / 12
            totalMonthlyInterest += debt.currentBalance * monthlyRate
        }
        return DebtSummary(
            totalBalance: totalBalance,
            totalMinimumPayment: totalMinPayment,
            totalMonthlyInterest: totalMonthlyInterest,
            debtCount: debts.count
        )
    }
}
