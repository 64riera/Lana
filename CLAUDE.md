# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project: "Lana" — iOS Personal Finance App

A native iOS personal finance app (freemium) for managing 100% of personal finances. Full product spec, phased roadmap, data model, and design system are in `plan-app-finanzas-ios.md` (this document is **the source of truth** for product scope and is written in Spanish — read it before any implementation work).

## Repository Status

The Xcode project is scaffolded and the design system is in place. Done so far:

- **Fase 0** — project scaffolding, iOS 26.4 / iPhone+iPad, Swift 6 strict concurrency, entitlements (Push, Sign in with Apple, CloudKit), folder structure, SwiftLint/SwiftFormat configs, Telemetry stubs.
- **Fase 1** — Design System (Colors, Typography, Spacing tokens), components (Buttons, Card, ListRow, EmptyState, LoadingView, SectionHeader, AmountText, CategoryIcon), helpers (HapticManager, CurrencyFormatter), DEBUG-only Component Gallery.

The temporary `Item.swift` model + `ContentView.swift` view from the Xcode template are still present and used as the production-visible UI placeholder. Both will be deleted in Fase 2 when real models and repositories land.

## Target Stack

- **Swift 6** + **SwiftUI** (iOS 17+; current deployment target is 26.4)
- **SwiftData** for local persistence; **CloudKit** for Premium sync (via `ModelConfiguration` with `cloudKitDatabase`)
- **Swift Charts**, **WidgetKit**, **App Intents**, **StoreKit 2**
- **Vision** + Claude Haiku API for OCR / AI categorization (Premium)
- Tooling: **SwiftLint** + **SwiftFormat**, **Sentry**, **TelemetryDeck**

## Architecture Rules (non-obvious, enforce strictly)

- **MVVM + Repositories + Use Cases** (clean-ish, no over-engineering).
- **SwiftUI views must never touch SwiftData directly.** Views → ViewModel → Repository (protocol). This is what makes the Free→Premium (Local↔CloudKit) swap possible without rewriting UI. Treat any direct `@Query` / `modelContext` use inside a feature view as a violation. (`ContentView.swift` violates this knowingly — it's marked tech debt and will be replaced in Fase 2.)
- **Folder layout** (under `Lana/Lana/`): `Core/{Models,Repositories,Services,Extensions}`, `Features/{Onboarding,Dashboard,Transactions,Budgets,Goals,Reports,Accounts,Settings,Paywall}`, `DesignSystem/{Components,Colors.swift,Typography.swift,Spacing.swift}`, `Resources/`. Synchronized folders (Xcode 16) — any file added inside `Lana/Lana/` is picked up automatically.
- **Repositories are protocol-first**; provide a Local implementation now and a Cloud implementation later. Same protocol, no UI changes.
- **Money is `Decimal`, never `Double`.** Floating-point errors accumulate across sums. Every model field for an amount must be `Decimal`.

## Core Data Model (minimum viable)

`Account`, `Transaction`, `Category`, `RecurringTransaction`, `Budget`, `Goal`, `Debt`, `CurrencyRate`. See plan §4 for fields.

## Localization & comments

Lana is built for international distribution (Americas + Europe). The two non-negotiable rules:

1. **All source-code comments are in English.** File headers, doc comments (`///`), inline comments (`//`), `MARK:` titles. No Spanish in `.swift`/`.entitlements` files. The product spec docs (`plan-app-finanzas-ios.md`, `README.md`) stay in Spanish — those are product/README, not code.

2. **All user-facing strings go through `Localizable.xcstrings`.** Located at `Lana/Lana/Resources/Localizable.xcstrings`. Source language is `en`; current translations: `en` + `es`. Adding a new language is a one-click in Xcode's String Catalog editor — no code changes required.

### How to write localized UI

- **Static UI labels** — pass a string literal. SwiftUI's APIs (`Text`, `Button`, `Label`, `NavigationLink`, `Section`, etc.) accept `LocalizedStringKey` and auto-look-up the translation:
  ```swift
  Text("Save")            // localized via the catalog
  Button("Cancel") { … }  // localized via the catalog
  ```
- **Dynamic data** (a merchant name, a user-typed account name, etc.) — use `Text(verbatim:)` so SwiftUI doesn't try to look it up:
  ```swift
  Text(verbatim: transaction.merchant)
  ```
- **Custom design-system components** with text parameters provide a dual-init pattern: a `LocalizedStringKey` overload for static labels and a `verbatim:` overload for dynamic content. See `ListRow`, `EmptyState`, `LoadingView`, `SectionHeader` in `DesignSystem/Components/` for the canonical shape and copy it for new components.
- **Errors**: domain errors conform to `LocalizedError` with `errorDescription` returning `String(localized: "key")`. Internal/developer errors (`fatalError`, asserts) stay English-only.
- **Date / number / currency formatting**: always go through `Date.FormatStyle` and `Decimal.formatted(.currency(code:).locale(...))`. Use `Locale.current` by default. Never instantiate `DateFormatter` or `NumberFormatter` (the latter is also not `Sendable`).

### When NOT to localize

- Internal logging strings (`OSLog`).
- Telemetry event names.
- The `Features/_DebugGallery/ComponentGallery.swift` (DEBUG-only dev tool — uses `Text(verbatim:)` for sample copy to keep content out of the catalog).
- SF Symbol identifiers, file paths, code identifiers.

## Working Conventions

1. **Work one phase at a time.** Do not start Fase N+1 until Fase N is complete and tested. Phases are defined in `plan-app-finanzas-ios.md` §6 (Fase 0 through Fase 18).
2. After completing a phase, write a brief summary: what was done, files created/modified, and how to test it.
3. **Conventional commits** (`feat:`, `fix:`, `refactor:`, `chore:`, `docs:`, `test:`), atomic.
4. Unit tests are required for repositories and critical services (not for everything).
5. If a technical decision is unclear, propose 2–3 options before implementing rather than picking silently.
6. The product positions itself against polished competitors (Copilot Money, Monarch, Linear-level minimalism) — quality over speed.

## Code quality (DRY / SOLID / clarity)

Pragmatic, not dogmatic. The goal is readable code that is easy to change, not perfect adherence to a textbook.

1. **DRY threshold**: extract a helper / modifier / function when you see the **third** occurrence of a pattern, not earlier. Two is coincidence, three is a pattern. Premature DRY is worse than duplication — the wrong abstraction is harder to undo than two copies of a function.
2. **Single Responsibility per type**: each `struct`, `class`, `enum` should have one reason to change. File-level SRP is looser — keep tightly related types together when they evolve together (see `Telemetry.swift`, which holds both `TelemetryClient` and `CrashReporter` because they ship as one observability layer).
3. **Open/Closed via composition**: extend behavior with new types, view modifiers, and convenience inits — not by editing existing ones. The dual-init pattern in `ListRow` / `EmptyState` / `LoadingView` / `SectionHeader` is the canonical example.
4. **Interface Segregation**: keep protocols narrow. ≤ 5 methods is a healthy smell-test. If a protocol has groups of unrelated methods, split it.
5. **Dependency Inversion only where substitution matters**: protocols belong to things with multiple real implementations (`Repository` for Local↔Cloud, telemetry sinks for Sentry/TelemetryDeck/Noop). Do not protocol-wrap value types like formatters or pure helpers — that's protocol-spam.
6. **No premature abstraction**: never introduce a base class / protocol / generic for "future flexibility". Wait for the second concrete need, then refactor with full information.
7. **Magic numbers go in design tokens**, not inline. If you write a number in a view body that isn't 0 or 1, you owe an entry in `LanaSpacing` / `LanaRadius` / `LanaStroke` / `LanaOpacity` / `LanaSize` (all in `DesignSystem/Spacing.swift`). Standard press feel lives in `lanaPressFeedback` (`DesignSystem/ViewModifiers/PressFeedback.swift`).
8. **Function size**: aim for ≤ 30 lines per function body, ≤ 200 lines per type. Heuristics, not hard limits — long is fine if the function is straight-line and obvious.
9. **Naming**: clear over clever. Spell out names. `tx` is bad, `transaction` is good. The `lanaXxx` prefix on design tokens makes them findable from anywhere via autocomplete.
10. **Comments explain *why***. Code explains *how*. Delete a comment if it just restates the next line. Keep a comment if it captures intent, a tradeoff, a non-obvious constraint, or a TODO with context.
11. **No protocol-spam for testing**: adding a protocol "in case we want to mock it" is the #1 architectural smell. Mock at the SwiftUI environment level or with an in-memory implementation; don't add abstraction layers for tests alone.

## Build / verify

```sh
xcodebuild -project Lana/Lana.xcodeproj -scheme Lana \
  -destination 'generic/platform=iOS Simulator' build
```

Lint / format (after `brew install swiftlint swiftformat`):

```sh
swiftlint
swiftformat .
```
