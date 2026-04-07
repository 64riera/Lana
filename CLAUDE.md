# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Repository Status

This repo currently contains **only a planning document** (`plan-app-finanzas-ios.md`) — no Xcode project, no source code, no build system yet. The first implementation task (Fase 0) is to scaffold the iOS project itself. Until then, there are no build/lint/test commands to run.

## Project: "Lana" — iOS Personal Finance App

A native iOS personal finance app (freemium) for managing 100% of personal finances. Full product spec, phased roadmap, data model, and design system are in `plan-app-finanzas-ios.md`. **Read that document before starting any implementation work** — it is the source of truth.

### Target Stack (per the plan)

- **Swift 6** + **SwiftUI** (iOS 17+)
- **SwiftData** for local persistence; **CloudKit** for Premium sync (via `ModelConfiguration` with `cloudKitDatabase`)
- **Swift Charts**, **WidgetKit**, **App Intents**, **StoreKit 2**
- **Vision** + Claude Haiku API for OCR / AI categorization (Premium)
- Tooling: **SwiftLint** + **SwiftFormat**, **Sentry**, **TelemetryDeck**

### Architecture Rules (non-obvious, enforce strictly)

- **MVVM + Repositories + Use Cases** (clean-ish, no over-engineering).
- **SwiftUI views must never touch SwiftData directly.** Views → ViewModel → Repository (protocol). This is what makes the Free→Premium (Local↔CloudKit) swap possible without rewriting UI. Treat any direct `@Query` / `modelContext` use inside a feature view as a violation.
- Folder layout: `App/{Core,Features,DesignSystem,Resources}` where `Core/` holds `Models/`, `Repositories/` (protocol + LocalRepo + CloudRepo), `Services/`, `Extensions/`. Each feature (Onboarding, Dashboard, Transactions, Budgets, Goals, Reports, Accounts, Settings, Paywall) lives under `Features/`.
- Repositories are **protocol-first**; provide a Local implementation now and a Cloud implementation later. Same protocol, no UI changes.

### Core Data Model (minimum viable)

`Account`, `Transaction`, `Category`, `RecurringTransaction`, `Budget`, `Goal`, `Debt`, `CurrencyRate`. See plan §4 for fields.

## Working Conventions (from plan §9)

1. **Work one phase at a time.** Do not start Fase N+1 until Fase N is complete and tested. Phases are defined in `plan-app-finanzas-ios.md` §6 (Fase 0 through Fase 18).
2. After completing a phase, write a brief summary: what was done, files created/modified, and how to test it.
3. **Conventional commits** (`feat:`, `fix:`, `refactor:`, …), atomic.
4. Unit tests are required for repositories and critical services (not for everything).
5. If a technical decision is unclear, propose 2–3 options before implementing rather than picking silently.
6. The product positions itself against polished competitors (Copilot Money, Monarch, Linear-level minimalism) — quality over speed.

## Language

The planning document and product copy are in **Spanish** (target market includes Mexico — MXN is a first-class currency, SAT export is on the roadmap). Default user-facing strings to Spanish; localize ES/EN in Fase 17.
