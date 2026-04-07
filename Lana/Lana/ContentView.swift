//
//  ContentView.swift
//  Lana
//
//  Created by Sergio Rivera on 06/04/26.
//
//  Phase 2 placeholder. The first real production view is the
//  Onboarding flow in Fase 3, which will replace this file entirely.
//
//  This view exists to give a visual sanity check that the app
//  launches, the SwiftData container is wired up, the seeder ran,
//  and the repositories are reachable from the environment. It does
//  NOT violate the architecture rule — data access goes through a
//  small `WelcomeViewModel` that consumes injected repositories,
//  exactly the pattern every feature should follow.
//

import SwiftUI

struct ContentView: View {
    @Environment(\.repositories) private var repositories
    @State private var viewModel = WelcomeViewModel()

    var body: some View {
        VStack(spacing: LanaSpacing.xl) {
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 72, weight: .regular))
                .foregroundStyle(Color.lanaAccent)
                .symbolRenderingMode(.hierarchical)

            VStack(spacing: LanaSpacing.sm) {
                Text(verbatim: "Lana")
                    .font(.lanaDisplay)
                    .foregroundStyle(Color.lanaPrimaryText)

                Text(verbatim: "Phase 2 — data layer ready")
                    .font(.lanaSubheadline)
                    .foregroundStyle(Color.lanaSecondaryText)
            }

            Card {
                VStack(spacing: LanaSpacing.md) {
                    statRow(label: "Categories seeded", value: viewModel.categoryCount)
                    Divider()
                    statRow(label: "Active accounts", value: viewModel.accountCount)
                }
            }
            .padding(.horizontal, LanaSpacing.xl)
        }
        .padding(LanaSpacing.lg)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.lanaBackground)
        .task { await viewModel.load(from: repositories) }
    }

    private func statRow(label: String, value: Int) -> some View {
        HStack {
            Text(verbatim: label)
                .font(.lanaSubheadline)
                .foregroundStyle(Color.lanaSecondaryText)
            Spacer()
            Text(verbatim: "\(value)")
                .font(.lanaBodyEmphasis)
                .monospacedDigit()
                .foregroundStyle(Color.lanaPrimaryText)
        }
    }
}

// MARK: - WelcomeViewModel
//
// Tiny @Observable view model. It only knows how to count things via
// the injected repositories — no SwiftData types reach this layer.
// When Onboarding lands in Fase 3 this whole file (view + view model)
// gets replaced wholesale.

@MainActor
@Observable
final class WelcomeViewModel {
    private(set) var categoryCount: Int = 0
    private(set) var accountCount: Int = 0

    func load(from repositories: LanaRepositories?) async {
        guard let repositories else { return }
        do {
            categoryCount = try await repositories.category.fetchAll().count
            accountCount = try await repositories.account.fetchAll().count
        } catch {
            // Best-effort. The placeholder simply shows zeros if
            // anything goes wrong; the unit tests cover correctness.
        }
    }
}
