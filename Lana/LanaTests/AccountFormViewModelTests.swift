//
//  AccountFormViewModelTests.swift
//  LanaTests
//
//  Tests for account form validation, save, archive and delete.
//

import Foundation
import Testing
@testable import Lana

@MainActor
struct AccountFormViewModelTests {
    private func makeVM(
        mode: AccountFormViewModel.Mode = .create
    ) throws -> (AccountFormViewModel, TestSupport.Fixture) {
        let fixture = try TestSupport.makeFixture()
        let vm = AccountFormViewModel(mode: mode, repositories: fixture.repositories)
        return (vm, fixture)
    }

    @Test func canSaveRequiresName() throws {
        let (vm, _) = try makeVM()
        vm.name = "   "
        #expect(!vm.canSave)
        vm.name = "Checking"
        #expect(vm.canSave)
    }

    @Test func saveCreatesAccount() async throws {
        let (vm, fixture) = try makeVM()
        vm.name = "My Debit"
        vm.type = .debit
        vm.initialBalanceBuffer = "5000"
        vm.includeInTotals = true

        let ok = await vm.save()
        #expect(ok)

        let accounts = try await fixture.repositories.account.fetchAll()
        #expect(accounts.count == 1)
        #expect(accounts.first?.name == "My Debit")
        #expect(accounts.first?.type == .debit)
        #expect(accounts.first?.initialBalance == 5000)
    }

    @Test func saveCreditCardStoresLimitAndDays() async throws {
        let (vm, fixture) = try makeVM()
        vm.name = "Visa"
        vm.type = .credit
        vm.creditLimitBuffer = "15000"
        vm.statementCutoffDay = 20
        vm.paymentDueDay = 5

        let ok = await vm.save()
        #expect(ok)

        let accounts = try await fixture.repositories.account.fetchAll()
        let card = accounts.first!
        #expect(card.creditLimit == 15000)
        #expect(card.statementCutoffDay == 20)
        #expect(card.paymentDueDay == 5)
    }

    @Test func editUpdatesAccount() async throws {
        let fixture = try TestSupport.makeFixture()
        let account = Account(name: "Old Name", type: .cash)
        try await fixture.repositories.account.create(account)

        let vm = AccountFormViewModel(mode: .edit(account), repositories: fixture.repositories)
        vm.name = "New Name"
        vm.type = .savings

        let ok = await vm.save()
        #expect(ok)
        #expect(account.name == "New Name")
        #expect(account.type == .savings)
    }

    @Test func archiveSoftDeletes() async throws {
        let fixture = try TestSupport.makeFixture()
        let account = Account(name: "To Archive", type: .debit)
        try await fixture.repositories.account.create(account)

        let vm = AccountFormViewModel(mode: .edit(account), repositories: fixture.repositories)
        let ok = await vm.archive()
        #expect(ok)
        #expect(account.isArchived)

        let active = try await fixture.repositories.account.fetchActive()
        #expect(active.isEmpty)
    }

    @Test func deleteRemovesAccount() async throws {
        let fixture = try TestSupport.makeFixture()
        let account = Account(name: "To Delete", type: .cash)
        try await fixture.repositories.account.create(account)

        let vm = AccountFormViewModel(mode: .edit(account), repositories: fixture.repositories)
        let ok = await vm.delete()
        #expect(ok)

        let all = try await fixture.repositories.account.fetchAll()
        #expect(all.isEmpty)
    }

    @Test func nonCreditTypeClearsCreditFields() async throws {
        let (vm, fixture) = try makeVM()
        vm.name = "Savings"
        vm.type = .credit
        vm.creditLimitBuffer = "10000"
        vm.statementCutoffDay = 15
        vm.paymentDueDay = 3
        // Switch back to savings
        vm.type = .savings

        let ok = await vm.save()
        #expect(ok)

        let accounts = try await fixture.repositories.account.fetchAll()
        let saved = accounts.first!
        #expect(saved.creditLimit == 0)
        #expect(saved.statementCutoffDay == 0)
        #expect(saved.paymentDueDay == 0)
    }
}
