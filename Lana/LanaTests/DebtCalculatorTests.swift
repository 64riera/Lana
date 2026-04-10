//
//  DebtCalculatorTests.swift
//  LanaTests
//
//  Pure-function tests for debt payoff math.
//

import Foundation
import Testing
@testable import Lana

@MainActor
struct DebtCalculatorTests {
    // MARK: - Progress

    @Test func progressFractionComputes() {
        let debt = Debt(
            name: "Card", principal: 10000, currentBalance: 7000,
            annualInterestRate: 0.18, minimumPayment: 300
        )
        let progress = DebtCalculator.progress(for: debt)
        #expect(progress.fraction == 0.3) // 3000/10000
        #expect(progress.paidDown == 3000)
        #expect(progress.monthlyInterest == 105) // 7000 * 0.18/12
    }

    @Test func progressForPaidOffDebt() {
        let debt = Debt(
            name: "Done", principal: 5000, currentBalance: 0,
            paidOffAt: Date()
        )
        let progress = DebtCalculator.progress(for: debt)
        #expect(progress.fraction == 1.0)
        #expect(progress.paidDown == 5000)
    }

    // MARK: - Amortization

    @Test func amortizeZeroInterest() {
        let result = DebtCalculator.amortize(
            balance: 1200, annualRate: 0, monthlyPayment: 100
        )
        #expect(result?.months == 12)
        #expect(result?.totalInterest == 0)
    }

    @Test func amortizeWithInterest() {
        let result = DebtCalculator.amortize(
            balance: 1000, annualRate: Decimal(0.12), monthlyPayment: 100
        )
        #expect(result != nil)
        // With 1% monthly interest, it takes ~11 months
        #expect(result!.months == 11)
        #expect(result!.totalInterest > 0)
    }

    @Test func amortizeInsufficientPaymentReturnsNil() {
        // Payment of 10 doesn't cover monthly interest of 15 (1000 * 18% / 12)
        let result = DebtCalculator.amortize(
            balance: 1000, annualRate: Decimal(0.18), monthlyPayment: 10
        )
        #expect(result == nil)
    }

    @Test func amortizeZeroBalanceReturnsZero() {
        let result = DebtCalculator.amortize(
            balance: 0, annualRate: Decimal(0.18), monthlyPayment: 100
        )
        #expect(result?.months == 0)
    }

    // MARK: - Target payoff

    @Test func paymentForTargetZeroRate() {
        let payment = DebtCalculator.paymentForTarget(
            balance: 1200, annualRate: 0, targetMonths: 12
        )
        #expect(payment == 100)
    }

    @Test func paymentForTargetWithRate() {
        let payment = DebtCalculator.paymentForTarget(
            balance: 10000, annualRate: Decimal(0.12), targetMonths: 12
        )
        #expect(payment != nil)
        // Should be roughly 888.49 (standard annuity)
        #expect(payment! > 880 && payment! < 900)
    }

    @Test func paymentForTargetInvalidInputsNil() {
        #expect(DebtCalculator.paymentForTarget(balance: 0, annualRate: 0, targetMonths: 12) == nil)
        #expect(DebtCalculator.paymentForTarget(balance: 1000, annualRate: 0, targetMonths: 0) == nil)
    }

    // MARK: - Strategy ordering

    @Test func snowballOrdersSmallestFirst() {
        let a = Debt(name: "Big", principal: 10000, currentBalance: 8000, annualInterestRate: 0.10)
        let b = Debt(name: "Small", principal: 2000, currentBalance: 1000, annualInterestRate: 0.20)
        let c = Debt(name: "Medium", principal: 5000, currentBalance: 3000, annualInterestRate: 0.15)
        let ordered = DebtCalculator.snowballOrder([a, b, c])
        #expect(ordered.map(\.name) == ["Small", "Medium", "Big"])
    }

    @Test func avalancheOrdersHighestRateFirst() {
        let a = Debt(name: "Low", principal: 10000, currentBalance: 8000, annualInterestRate: 0.05)
        let b = Debt(name: "High", principal: 2000, currentBalance: 1000, annualInterestRate: 0.25)
        let c = Debt(name: "Mid", principal: 5000, currentBalance: 3000, annualInterestRate: 0.15)
        let ordered = DebtCalculator.avalancheOrder([a, b, c])
        #expect(ordered.map(\.name) == ["High", "Mid", "Low"])
    }

    // MARK: - Summary

    @Test func summaryAggregatesTotals() {
        let debts = [
            Debt(name: "A", principal: 5000, currentBalance: 3000, annualInterestRate: Decimal(0.12), minimumPayment: 100),
            Debt(name: "B", principal: 2000, currentBalance: 1000, annualInterestRate: Decimal(0.24), minimumPayment: 50),
        ]
        let summary = DebtCalculator.summary(for: debts)
        #expect(summary.totalBalance == 4000)
        #expect(summary.totalMinimumPayment == 150)
        #expect(summary.debtCount == 2)
        // Monthly interest: 3000*0.01 + 1000*0.02 = 30 + 20 = 50
        #expect(summary.totalMonthlyInterest == 50)
    }
}
