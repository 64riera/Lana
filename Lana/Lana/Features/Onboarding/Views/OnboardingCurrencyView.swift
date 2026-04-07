//
//  OnboardingCurrencyView.swift
//  Lana
//
//  Step 2: pick the user's primary currency. Defaults to the device
//  locale's currency so most users tap "Continue" without changing
//  anything.
//
//  The list is a curated set of major currencies covering Lana's
//  target markets (Americas + Europe). Power users can change the
//  account currency later from the accounts screen (Fase 5+); we
//  intentionally don't surface every ISO 4217 code here — that
//  would turn a 5-second step into a long scroll.
//
//  When a third caller needs this same list, lift it into a shared
//  helper. Until then, keeping it local prevents premature abstraction.
//

import SwiftUI

struct OnboardingCurrencyView: View {
    @Bindable var viewModel: OnboardingViewModel

    private struct CurrencyOption: Identifiable {
        let code: String
        let name: LocalizedStringKey
        var id: String { code }
    }

    /// Curated list. Order matters — most-likely picks at the top.
    private let currencies: [CurrencyOption] = [
        CurrencyOption(code: "MXN", name: "Mexican peso"),
        CurrencyOption(code: "USD", name: "US dollar"),
        CurrencyOption(code: "EUR", name: "Euro"),
        CurrencyOption(code: "GBP", name: "British pound"),
        CurrencyOption(code: "BRL", name: "Brazilian real"),
        CurrencyOption(code: "ARS", name: "Argentine peso"),
        CurrencyOption(code: "CLP", name: "Chilean peso"),
        CurrencyOption(code: "COP", name: "Colombian peso"),
        CurrencyOption(code: "PEN", name: "Peruvian sol"),
        CurrencyOption(code: "CAD", name: "Canadian dollar"),
        CurrencyOption(code: "CHF", name: "Swiss franc"),
        CurrencyOption(code: "JPY", name: "Japanese yen"),
    ]

    var body: some View {
        VStack(spacing: 0) {
            header

            ScrollView {
                VStack(spacing: LanaSpacing.sm) {
                    ForEach(currencies) { currency in
                        currencyRow(currency)
                    }
                }
                .padding(.horizontal, LanaSpacing.lg)
                .padding(.vertical, LanaSpacing.md)
            }

            Button("Continue") {
                viewModel.advance()
            }
            .buttonStyle(.lanaPrimary)
            .padding(.horizontal, LanaSpacing.xl)
            .padding(.bottom, LanaSpacing.xl)
        }
    }

    private var header: some View {
        VStack(spacing: LanaSpacing.sm) {
            Text("Choose your currency")
                .font(.lanaTitle)
                .foregroundStyle(Color.lanaPrimaryText)
                .multilineTextAlignment(.center)

            Text("You can change this later in settings.")
                .font(.lanaSubheadline)
                .foregroundStyle(Color.lanaSecondaryText)
                .multilineTextAlignment(.center)
        }
        .padding(.horizontal, LanaSpacing.xl)
        .padding(.top, LanaSpacing.xxl)
        .padding(.bottom, LanaSpacing.lg)
    }

    private func currencyRow(_ currency: CurrencyOption) -> some View {
        let isSelected = viewModel.selectedCurrencyCode == currency.code
        return Button {
            HapticManager.shared.impact(.light)
            viewModel.selectedCurrencyCode = currency.code
        } label: {
            HStack(spacing: LanaSpacing.md) {
                Text(verbatim: currency.code)
                    .font(.lanaBodyEmphasis)
                    .foregroundStyle(Color.lanaPrimaryText)
                    .frame(width: 48, alignment: .leading)

                Text(currency.name)
                    .font(.lanaBody)
                    .foregroundStyle(Color.lanaSecondaryText)

                Spacer()

                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.title3)
                        .foregroundStyle(Color.lanaAccent)
                }
            }
            .padding(.horizontal, LanaSpacing.lg)
            .padding(.vertical, LanaSpacing.md)
            .frame(minHeight: LanaSize.minTouchTarget)
            .background {
                RoundedRectangle(cornerRadius: LanaRadius.md, style: .continuous)
                    .fill(
                        isSelected
                            ? Color.lanaAccent.opacity(LanaOpacity.subtleTint)
                            : Color.lanaSecondaryBackground
                    )
            }
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    OnboardingCurrencyView(viewModel: OnboardingViewModel())
        .background(Color.lanaBackground)
}
