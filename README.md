# Lana

App iOS nativa de finanzas personales 360°.

> Plan maestro completo en [`plan-app-finanzas-ios.md`](./plan-app-finanzas-ios.md).
> Guía operativa para Claude Code en [`CLAUDE.md`](./CLAUDE.md).

## Stack

- Swift 6 + SwiftUI (iOS 17+, target actual 26.4)
- SwiftData (local) + CloudKit (sync Premium)
- Arquitectura **MVVM + Repositorios** — las vistas SwiftUI nunca tocan SwiftData directamente.

## Estructura

```
lana/                              ← raíz del repo
├── plan-app-finanzas-ios.md       ← fuente de verdad del producto
├── CLAUDE.md                      ← instrucciones para Claude Code
└── Lana/                          ← proyecto Xcode
    ├── Lana.xcodeproj
    └── Lana/                      ← código fuente (synchronized folder, Xcode 16)
        ├── LanaApp.swift
        ├── Lana.entitlements
        ├── Core/
        │   ├── Models/
        │   ├── Repositories/
        │   ├── Services/Telemetry/
        │   └── Extensions/
        ├── Features/
        │   ├── Onboarding/
        │   ├── Dashboard/
        │   ├── Transactions/
        │   ├── Budgets/
        │   ├── Goals/
        │   ├── Reports/
        │   ├── Accounts/
        │   ├── Settings/
        │   └── Paywall/
        ├── DesignSystem/
        └── Resources/
```

## Setup local

Requisitos:

- macOS con Xcode 16+ (target iOS 26.4)
- Cuenta de Apple Developer activa (para CloudKit/Sign in with Apple en device)

Tooling opcional pero recomendado:

```sh
brew install swiftlint swiftformat
```

Correr lint y formato manualmente:

```sh
swiftlint
swiftformat .
```

## Build

Abrir `Lana/Lana.xcodeproj` en Xcode y correr en simulador. O desde terminal:

```sh
xcodebuild -project Lana/Lana.xcodeproj \
           -scheme Lana \
           -destination 'generic/platform=iOS Simulator' \
           build
```

## Capabilities pendientes (acción manual)

Estas viven en `Lana/Lana/Lana.entitlements` pero requieren registro en
App Store Connect antes de poder firmar para device:

- **CloudKit container** `iCloud.sergio.Lana` — crear en CloudKit Console.
- **In-App Purchase** — activar capability para `sergio.Lana` en App Store Connect.
- **Sign in with Apple** — activar capability para `sergio.Lana`.
- **Push Notifications** — generar APNs key.

Para simulator todo funciona en seco sin estos pasos.

## Convenciones

- Una fase a la vez (ver plan §6).
- Conventional commits: `feat:`, `fix:`, `refactor:`, `chore:`, `docs:`, `test:`.
- Vistas SwiftUI **nunca** tocan SwiftData directamente — siempre vía ViewModel + Repository protocolo.
