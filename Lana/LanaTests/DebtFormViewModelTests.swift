//
//  DebtFormViewModelTests.swift
//  LanaTests
//
//  Tests for debt form validation, save, payment, and delete.
//

import Foundation
import Testing
@testable import Lana

@MainActor
struct DebtFormViewModelTests {
    private func makeVM(
        mode: DebtFormViewModel.Mode = .create
    ) throws -> (DebtFormViewModel, TestSupport.Fixture) {
        let fixture = try TestSupport.makeFixture()
        let vm = DebtFormViewModel(mode: mode, repositories: fixture.repositories)
        return (vm, fixture)
    }

    @Test func canSaveRequiresNameAndPrincipal() throws {
        let (vm, _) = try makeVM()
        vm.name = ""
        vm.principalBuffer = "1000"
        #expect(!vm.canSave)
        vm.name = "Card"
        vm.principalBuffer = ""
        #expect(!vm.canSave)
        vm.principalBuffer = "5000"
        vm.currentBalanceBuffer = "3000"
        #expect(vm.canSave)
    }

    @Test func saveCreatesDebt() async throws {
        let (vm, fixture) = try makeVM()
        vm.name = "Visa"
        vm.principalBuffer = "10000"
        vm.currentBalanceBuffer = "8000"
        vm.annualRateBuffer = "18"
        vm.minimumPaymentBuffer = "300"
        vm.dueDayOfMonth = 15
        vm.strategy = .avalanche

        let ok = await vm.save()
        #expect(ok)

        let debts = try await fixture.repositories.debt.fetchAll()
        #expect(debts.count == 1)
        let debt = debts.first!
        #expect(debt.name == "Visa")
        #expect(debt.principal == 10000)
        #expect(debt.currentBalance == 8000)
        #expect(debt.annualInterestRate == Decimal(string: "0.18")!)
        #expect(debt.minimumPayment == 300)
        #expect(debt.strategy == .avalanche)
    }

    @Test func editUpdatesDebt() async throws {
        let fixture = try TestSupport.makeFixture()
        let debt = Debt(name: "Old", principal: 5000, currentBalance: 3000)
        try await fixture.repositories.debt.create(debt)

        let vm = DebtFormViewModel(mode: .edit(debt), repositories: fixture.repositories)
        vm.name = "Updated"
        vm.principalBuffer = "6000"

        let ok = await vm.save()
        #expect(ok)
        #expect(debt.name == "Updated")
        #expect(debt.principal == 6000)
    }

    @Test func makePaymentReducesBalance() async throws {
        let fixture = try TestSupport.makeFixture()
        let debt = Debt(name: "Card", principal: 5000, currentBalance: 3000)
        try await fixture.repositories.debt.create(debt)

        let vm = DebtFormViewModel(mode: .edit(debt), repositories: fixture.repositories)
        vm.paymentBuffer = "1000"

        let ok = await vm.makePayment()
        #expect(ok)
        #expect(debt.currentBalance == 2000)
        #expect(debt.paidOffAt == nil)
    }

    @Test func makePaymentAutoMarksPaidOff() async throws {
        let fixture = try TestSupport.makeFixture()
        let debt = Debt(name: "Card", principal: 5000, currentBalance: 500)
        try await fixture.repositories.debt.create(debt)

        let vm = DebtFormViewModel(mode: .edit(debt), repositories: fixture.repositories)
        vm.paymentBuffer = "500"

        let ok = await vm.makePayment()
        #expect(ok)
        #expect(debt.currentBalance == 0)
        #expect(debt.paidOffAt != nil)
    }

    @Test func deleteRemovesDebt() async throws {
        let fixture = try TestSupport.makeFixture()
        let debt = Debt(name: "To Delete", principal: 1000, currentBalance: 500)
        try await fixture.repositories.debt.create(debt)

        let vm = DebtFormViewModel(mode: .edit(debt), repositories: fixture.repositories)
        let ok = await vm.delete()
        #expect(ok)

        let all = try await fixture.repositories.debt.fetchAll()
        #expect(all.isEmpty)
    }

    @Test func loadPopulatesAccounts() async throws {
        let fixture = try TestSupport.makeFixture()
        let account = Account(name: "Checking", type: .debit)
        try await fixture.repositories.account.create(account)

        let vm = DebtFormViewModel(mode: .create, repositories: fixture.repositories)
        await vm.load()
        #expect(vm.allAccounts.count == 1)
    }
}
