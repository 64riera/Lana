//
//  OnboardingFirstAccountView.swift
//  Lana
//
//  Step 3: name the user's first account and set its starting balance.
//  Backed by the cash account that the seeder created on first launch
//  — `OnboardingViewModel.finish` updates that account in place rather
//  than creating a duplicate.
//
//  Tapping "Get started" runs the async finish via the closure passed
//  in from the flow container; the container owns the repositories
//  reference so this view stays decoupled from the environment lookup.
//

import SwiftUI

struct OnboardingFirstAccountView: View {
    @Bindable var viewModel: OnboardingViewModel
    let onFinish: () async -> Void

    @FocusState private var focusedField: Field?

    private enum Field { case name, balance }

    var body: some View {
        VStack(spacing: 0) {
            header

            ScrollView {
                VStack(spacing: LanaSpacing.lg) {
                    nameField
                    balanceField
                    helperText
                }
                .padding(.horizontal, LanaSpacing.xl)
                .padding(.top, LanaSpacing.lg)
            }

            Button {
                Task { await onFinish() }
            } label: {
                if viewModel.isFinishing {
                    ProgressView()
                        .tint(.white)
                } else {
                    Text("Get started")
                }
            }
            .buttonStyle(.lanaPrimary)
            .disabled(viewModel.isFinishing)
            .padding(.horizontal, LanaSpacing.xl)
            .padding(.bottom, LanaSpacing.xl)
        }
        .onAppear { focusedField = .name }
    }

    private var header: some View {
        VStack(spacing: LanaSpacing.sm) {
            Text("Your first account")
                .font(.lanaTitle)
                .foregroundStyle(Color.lanaPrimaryText)
                .multilineTextAlignment(.center)

            Text("We added a cash wallet to start. Adjust it to match what you have today.")
                .font(.lanaSubheadline)
                .foregroundStyle(Color.lanaSecondaryText)
                .multilineTextAlignment(.center)
                .padding(.horizontal, LanaSpacing.lg)
        }
        .padding(.horizontal, LanaSpacing.xl)
        .padding(.top, LanaSpacing.xxl)
        .padding(.bottom, LanaSpacing.lg)
    }

    private var nameField: some View {
        VStack(alignment: .leading, spacing: LanaSpacing.xs) {
            Text("Account name")
                .font(.lanaSubheadlineEmphasis)
                .foregroundStyle(Color.lanaSecondaryText)

            TextField("Cash", text: $viewModel.accountName)
                .font(.lanaBody)
                .focused($focusedField, equals: .name)
                .submitLabel(.next)
                .onSubmit { focusedField = .balance }
                .padding(LanaSpacing.md)
                .background {
                    RoundedRectangle(cornerRadius: LanaRadius.md, style: .continuous)
                        .fill(Color.lanaSecondaryBackground)
                }
        }
    }

    private var balanceField: some View {
        VStack(alignment: .leading, spacing: LanaSpacing.xs) {
            Text("Starting balance")
                .font(.lanaSubheadlineEmphasis)
                .foregroundStyle(Color.lanaSecondaryText)

            HStack(spacing: LanaSpacing.sm) {
                Text(verbatim: viewModel.selectedCurrencyCode)
                    .font(.lanaBodyEmphasis)
                    .foregroundStyle(Color.lanaSecondaryText)

                TextField(
                    "0",
                    value: $viewModel.initialBalance,
                    format: .number.precision(.fractionLength(0...2))
                )
                .font(.lanaBody)
                .keyboardType(.decimalPad)
                .focused($focusedField, equals: .balance)
                .multilineTextAlignment(.trailing)
            }
            .padding(LanaSpacing.md)
            .background {
                RoundedRectangle(cornerRadius: LanaRadius.md, style: .continuous)
                    .fill(Color.lanaSecondaryBackground)
            }
        }
    }

    private var helperText: some View {
        Text("This is what's in this account right now. You can edit it later.")
            .font(.lanaCaption)
            .foregroundStyle(Color.lanaTertiaryText)
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

#Preview {
    OnboardingFirstAccountView(viewModel: OnboardingViewModel()) {}
        .background(Color.lanaBackground)
}
