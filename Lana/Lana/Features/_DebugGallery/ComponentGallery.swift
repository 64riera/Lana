//
//  ComponentGallery.swift
//  Lana
//
//  Galería interna de design tokens y componentes. Solo se compila en
//  builds DEBUG. Sirve para:
//   - inspeccionar visualmente cada token y componente
//   - validar dark mode con un toggle rápido
//   - asegurar que cualquier cambio al sistema de diseño no rompe nada
//
//  Cómo abrirla: en DEBUG, `LanaApp` muestra un `TabView` con esta
//  galería como segunda pestaña. En RELEASE no existe.
//

#if DEBUG
import SwiftUI

struct ComponentGallery: View {
    @State private var forceColorScheme: ColorScheme?

    var body: some View {
        NavigationStack {
            List {
                Section("Foundations") {
                    NavigationLink("Colors") { ColorsGallery() }
                    NavigationLink("Typography") { TypographyGallery() }
                    NavigationLink("Spacing & Radius") { SpacingGallery() }
                }

                Section("Components") {
                    NavigationLink("Buttons") { ButtonsGallery() }
                    NavigationLink("Card") { CardGallery() }
                    NavigationLink("ListRow") { ListRowGallery() }
                    NavigationLink("EmptyState") { EmptyStateGallery() }
                    NavigationLink("LoadingView") { LoadingViewGallery() }
                    NavigationLink("SectionHeader") { SectionHeaderGallery() }
                    NavigationLink("AmountText") { AmountTextGallery() }
                    NavigationLink("CategoryIcon") { CategoryIconGallery() }
                }

                Section("Helpers") {
                    NavigationLink("Haptics") { HapticsGallery() }
                    NavigationLink("CurrencyFormatter") { CurrencyFormatterGallery() }
                }
            }
            .navigationTitle("🎨 Lana DS")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button("Auto") { forceColorScheme = nil }
                        Button("Light") { forceColorScheme = .light }
                        Button("Dark") { forceColorScheme = .dark }
                    } label: {
                        Image(systemName: "circle.lefthalf.filled")
                    }
                }
            }
        }
        .preferredColorScheme(forceColorScheme)
    }
}

// MARK: - Foundations

private struct ColorsGallery: View {
    private struct Swatch: Identifiable {
        let id = UUID()
        let name: String
        let color: Color
    }

    private let brand: [Swatch] = [
        .init(name: "lanaAccent", color: .lanaAccent),
        .init(name: "lanaIncome", color: .lanaIncome),
        .init(name: "lanaExpense", color: .lanaExpense),
        .init(name: "lanaSuccess", color: .lanaSuccess),
        .init(name: "lanaWarning", color: .lanaWarning),
        .init(name: "lanaInfo", color: .lanaInfo),
    ]

    private let backgrounds: [Swatch] = [
        .init(name: "lanaBackground", color: .lanaBackground),
        .init(name: "lanaSecondaryBackground", color: .lanaSecondaryBackground),
        .init(name: "lanaTertiaryBackground", color: .lanaTertiaryBackground),
        .init(name: "lanaGroupedBackground", color: .lanaGroupedBackground),
    ]

    private let text: [Swatch] = [
        .init(name: "lanaPrimaryText", color: .lanaPrimaryText),
        .init(name: "lanaSecondaryText", color: .lanaSecondaryText),
        .init(name: "lanaTertiaryText", color: .lanaTertiaryText),
        .init(name: "lanaQuaternaryText", color: .lanaQuaternaryText),
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: LanaSpacing.lg) {
                section("Brand", swatches: brand)
                section("Backgrounds", swatches: backgrounds)
                section("Text", swatches: text)
            }
            .padding(LanaSpacing.lg)
        }
        .navigationTitle("Colors")
        .background(Color.lanaGroupedBackground)
    }

    private func section(_ title: String, swatches: [Swatch]) -> some View {
        VStack(alignment: .leading, spacing: LanaSpacing.sm) {
            Text(title.uppercased())
                .font(.lanaCaptionEmphasis)
                .foregroundStyle(Color.lanaSecondaryText)

            VStack(spacing: LanaSpacing.xs) {
                ForEach(swatches) { swatch in
                    HStack(spacing: LanaSpacing.md) {
                        RoundedRectangle(cornerRadius: LanaRadius.md, style: .continuous)
                            .fill(swatch.color)
                            .overlay(
                                RoundedRectangle(cornerRadius: LanaRadius.md, style: .continuous)
                                    .stroke(Color.lanaSeparator, lineWidth: LanaStroke.hairline)
                            )
                            .frame(width: 56, height: 40)
                        Text(swatch.name)
                            .font(.lanaSubheadline.monospaced())
                        Spacer()
                    }
                }
            }
            .padding(LanaSpacing.md)
            .background {
                RoundedRectangle(cornerRadius: LanaRadius.card, style: .continuous)
                    .fill(Color.lanaSecondaryGroupedBackground)
            }
        }
    }
}

private struct TypographyGallery: View {
    private struct Sample: Identifiable {
        let id = UUID()
        let name: String
        let font: Font
    }

    private let samples: [Sample] = [
        .init(name: "lanaDisplay", font: .lanaDisplay),
        .init(name: "lanaTitle", font: .lanaTitle),
        .init(name: "lanaTitle2", font: .lanaTitle2),
        .init(name: "lanaTitle3", font: .lanaTitle3),
        .init(name: "lanaHeadline", font: .lanaHeadline),
        .init(name: "lanaBody", font: .lanaBody),
        .init(name: "lanaBodyEmphasis", font: .lanaBodyEmphasis),
        .init(name: "lanaCallout", font: .lanaCallout),
        .init(name: "lanaSubheadline", font: .lanaSubheadline),
        .init(name: "lanaFootnote", font: .lanaFootnote),
        .init(name: "lanaCaption", font: .lanaCaption),
        .init(name: "lanaCaption2", font: .lanaCaption2),
    ]

    private let amounts: [Sample] = [
        .init(name: "lanaAmountHero", font: .lanaAmountHero),
        .init(name: "lanaAmountLarge", font: .lanaAmountLarge),
        .init(name: "lanaAmountMedium", font: .lanaAmountMedium),
        .init(name: "lanaAmountSmall", font: .lanaAmountSmall),
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: LanaSpacing.xl) {
                VStack(alignment: .leading, spacing: LanaSpacing.md) {
                    ForEach(samples) { sample in
                        VStack(alignment: .leading, spacing: LanaSpacing.xxs) {
                            Text("Pagaste $1,234 hoy")
                                .font(sample.font)
                            Text(sample.name)
                                .font(.lanaCaption.monospaced())
                                .foregroundStyle(Color.lanaTertiaryText)
                        }
                    }
                }

                Divider()

                VStack(alignment: .leading, spacing: LanaSpacing.md) {
                    Text("Amounts (monospaced digits)")
                        .font(.lanaCaptionEmphasis)
                        .foregroundStyle(Color.lanaSecondaryText)
                    ForEach(amounts) { sample in
                        VStack(alignment: .leading, spacing: LanaSpacing.xxs) {
                            Text("$12,345.67")
                                .font(sample.font)
                            Text(sample.name)
                                .font(.lanaCaption.monospaced())
                                .foregroundStyle(Color.lanaTertiaryText)
                        }
                    }
                }
            }
            .padding(LanaSpacing.lg)
        }
        .navigationTitle("Typography")
        .background(Color.lanaBackground)
    }
}

private struct SpacingGallery: View {
    private let spacings: [(String, CGFloat)] = [
        ("xxs", LanaSpacing.xxs),
        ("xs", LanaSpacing.xs),
        ("sm", LanaSpacing.sm),
        ("md", LanaSpacing.md),
        ("lg", LanaSpacing.lg),
        ("xl", LanaSpacing.xl),
        ("xxl", LanaSpacing.xxl),
        ("xxxl", LanaSpacing.xxxl),
    ]

    private let radii: [(String, CGFloat)] = [
        ("sm", LanaRadius.sm),
        ("md", LanaRadius.md),
        ("lg", LanaRadius.lg),
        ("card", LanaRadius.card),
        ("xl", LanaRadius.xl),
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: LanaSpacing.xl) {
                VStack(alignment: .leading, spacing: LanaSpacing.sm) {
                    Text("Spacing")
                        .font(.lanaCaptionEmphasis)
                        .foregroundStyle(Color.lanaSecondaryText)
                    ForEach(spacings, id: \.0) { name, value in
                        HStack(spacing: LanaSpacing.md) {
                            Text(name)
                                .font(.lanaSubheadline.monospaced())
                                .frame(width: 50, alignment: .leading)
                            Rectangle()
                                .fill(Color.lanaAccent)
                                .frame(width: value, height: 16)
                            Text("\(Int(value))pt")
                                .font(.lanaCaption.monospaced())
                                .foregroundStyle(Color.lanaTertiaryText)
                            Spacer()
                        }
                    }
                }

                VStack(alignment: .leading, spacing: LanaSpacing.sm) {
                    Text("Radius")
                        .font(.lanaCaptionEmphasis)
                        .foregroundStyle(Color.lanaSecondaryText)
                    HStack(spacing: LanaSpacing.md) {
                        ForEach(radii, id: \.0) { name, value in
                            VStack(spacing: LanaSpacing.xs) {
                                RoundedRectangle(cornerRadius: value, style: .continuous)
                                    .fill(Color.lanaAccent.opacity(0.2))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: value, style: .continuous)
                                            .stroke(Color.lanaAccent, lineWidth: LanaStroke.thin)
                                    )
                                    .frame(width: 56, height: 56)
                                Text(name)
                                    .font(.lanaCaption.monospaced())
                            }
                        }
                    }
                }
            }
            .padding(LanaSpacing.lg)
        }
        .navigationTitle("Spacing & Radius")
        .background(Color.lanaBackground)
    }
}

// MARK: - Components

private struct ButtonsGallery: View {
    @State private var disabled = false

    var body: some View {
        ScrollView {
            VStack(spacing: LanaSpacing.lg) {
                Toggle("Disabled", isOn: $disabled)
                    .padding(.bottom, LanaSpacing.md)

                Button("Agregar transacción") {}
                    .buttonStyle(.lanaPrimary)

                Button {} label: {
                    Label("Continuar", systemImage: "arrow.right")
                }
                .buttonStyle(.lanaPrimary)

                Button("Cancelar") {}
                    .buttonStyle(.lanaSecondary)

                HStack(spacing: LanaSpacing.md) {
                    Button("No") {}
                        .buttonStyle(.lanaSecondary)
                    Button("Sí, borrar") {}
                        .buttonStyle(.lanaPrimary)
                }

                Button("Compact") {}
                    .buttonStyle(.lanaPrimary(fullWidth: false))
            }
            .disabled(disabled)
            .padding(LanaSpacing.lg)
        }
        .navigationTitle("Buttons")
        .background(Color.lanaBackground)
    }
}

private struct CardGallery: View {
    var body: some View {
        ScrollView {
            VStack(spacing: LanaSpacing.lg) {
                Card {
                    VStack(alignment: .leading, spacing: LanaSpacing.sm) {
                        Text("Saldo total")
                            .font(.lanaSubheadline)
                            .foregroundStyle(Color.lanaSecondaryText)
                        AmountText(amount: 12_345.67, kind: .neutral, size: .hero)
                        Text("+$240 vs mes anterior")
                            .font(.lanaCaption)
                            .foregroundStyle(Color.lanaIncome)
                    }
                }

                Card {
                    HStack {
                        VStack(alignment: .leading) {
                            Text("Este mes")
                                .font(.lanaCaptionEmphasis)
                                .foregroundStyle(Color.lanaSecondaryText)
                            AmountText(amount: 8_240, kind: .expense, size: .large)
                        }
                        Spacer()
                        Image(systemName: "chart.bar.fill")
                            .font(.system(size: 36))
                            .foregroundStyle(Color.lanaAccent.opacity(0.3))
                    }
                }
            }
            .padding(LanaSpacing.lg)
        }
        .navigationTitle("Card")
        .background(Color.lanaBackground)
    }
}

private struct ListRowGallery: View {
    var body: some View {
        VStack(spacing: 0) {
            ListRow(title: "Starbucks", subtitle: "Hoy · Café") {
                CategoryIcon(symbol: "cup.and.saucer.fill", tint: .brown)
            } trailing: {
                AmountText(amount: 85, kind: .expense, size: .small)
            }
            Divider().padding(.leading, 56)

            ListRow(title: "Renta", subtitle: "1 abr · Vivienda") {
                CategoryIcon(symbol: "house.fill", tint: .blue)
            } trailing: {
                AmountText(amount: 12_000, kind: .expense, size: .small)
            }
            Divider().padding(.leading, 56)

            ListRow(title: "Sueldo", subtitle: "1 abr · Trabajo") {
                CategoryIcon(symbol: "banknote.fill", tint: .green)
            } trailing: {
                AmountText(amount: 25_000, kind: .income, size: .small)
            }
            Spacer()
        }
        .padding(LanaSpacing.lg)
        .navigationTitle("ListRow")
        .background(Color.lanaBackground)
    }
}

private struct EmptyStateGallery: View {
    var body: some View {
        EmptyState(
            symbol: "tray",
            title: "Sin transacciones",
            message: "Cuando registres tu primer movimiento aparecerá aquí.",
            actionTitle: "Agregar",
            action: {}
        )
        .navigationTitle("EmptyState")
        .background(Color.lanaBackground)
    }
}

private struct LoadingViewGallery: View {
    var body: some View {
        LoadingView(message: "Sincronizando con iCloud…")
            .navigationTitle("LoadingView")
            .background(Color.lanaBackground)
    }
}

private struct SectionHeaderGallery: View {
    var body: some View {
        VStack(alignment: .leading, spacing: LanaSpacing.lg) {
            SectionHeader(title: "Hoy")
            SectionHeader(title: "Cuentas", actionTitle: "Ver todas", action: {})
            Spacer()
        }
        .navigationTitle("SectionHeader")
        .background(Color.lanaBackground)
    }
}

private struct AmountTextGallery: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .trailing, spacing: LanaSpacing.lg) {
                AmountText(amount: 12_345.67, kind: .neutral, size: .hero)
                AmountText(amount: 25_000, kind: .income, size: .large)
                AmountText(amount: 1_234.50, kind: .expense, size: .medium)
                AmountText(amount: 85, kind: .expense, size: .small)
                Divider()
                AmountText(amount: 12_345, kind: .neutral, size: .hero, compact: true)
                AmountText(amount: 999.99, kind: .income, size: .medium, showSign: false)

                Divider()
                Text("Otras divisas")
                    .font(.lanaCaptionEmphasis)
                    .foregroundStyle(Color.lanaSecondaryText)
                AmountText(amount: 199.99, kind: .neutral, formatter: .usd, size: .medium)
                AmountText(amount: 49.50, kind: .neutral, formatter: .eur, size: .medium)
            }
            .frame(maxWidth: .infinity)
            .padding(LanaSpacing.lg)
        }
        .navigationTitle("AmountText")
        .background(Color.lanaBackground)
    }
}

private struct CategoryIconGallery: View {
    private let icons: [(String, Color)] = [
        ("cup.and.saucer.fill", .brown),
        ("fork.knife", .orange),
        ("house.fill", .blue),
        ("car.fill", .gray),
        ("cart.fill", .pink),
        ("heart.fill", .red),
        ("gamecontroller.fill", .purple),
        ("airplane", .cyan),
    ]

    var body: some View {
        ScrollView {
            VStack(spacing: LanaSpacing.xl) {
                ForEach([CategoryIcon.Size.small, .medium, .large], id: \.diameter) { size in
                    VStack(alignment: .leading, spacing: LanaSpacing.sm) {
                        Text(label(for: size))
                            .font(.lanaCaptionEmphasis)
                            .foregroundStyle(Color.lanaSecondaryText)
                        HStack(spacing: LanaSpacing.md) {
                            ForEach(icons, id: \.0) { symbol, tint in
                                CategoryIcon(symbol: symbol, tint: tint, size: size)
                            }
                        }
                    }
                }
            }
            .padding(LanaSpacing.lg)
        }
        .navigationTitle("CategoryIcon")
        .background(Color.lanaBackground)
    }

    private func label(for size: CategoryIcon.Size) -> String {
        switch size {
        case .small: "Small (32pt)"
        case .medium: "Medium (40pt)"
        case .large: "Large (56pt)"
        }
    }
}

// MARK: - Helpers

private struct HapticsGallery: View {
    var body: some View {
        List {
            Section("Impact") {
                Button("Light") { HapticManager.shared.impact(.light) }
                Button("Medium") { HapticManager.shared.impact(.medium) }
                Button("Heavy") { HapticManager.shared.impact(.heavy) }
                Button("Soft") { HapticManager.shared.impact(.soft) }
                Button("Rigid") { HapticManager.shared.impact(.rigid) }
            }
            Section("Notification") {
                Button("Success") { HapticManager.shared.success() }
                Button("Warning") { HapticManager.shared.warning() }
                Button("Error") { HapticManager.shared.error() }
            }
            Section("Selection") {
                Button("Selection changed") { HapticManager.shared.selectionChanged() }
            }
        }
        .navigationTitle("Haptics")
    }
}

private struct CurrencyFormatterGallery: View {
    private let amounts: [Decimal] = [0, 1, 99.99, 1_234.56, 12_345.67, 1_234_567.89]

    var body: some View {
        List {
            Section("MXN (es_MX)") {
                ForEach(amounts, id: \.self) { amount in
                    HStack {
                        Text("\(amount as NSDecimalNumber)")
                            .font(.lanaCaption.monospaced())
                            .foregroundStyle(Color.lanaTertiaryText)
                        Spacer()
                        Text(CurrencyFormatter.mxn.string(from: amount))
                            .font(.lanaBody)
                    }
                }
            }
            Section("USD (en_US)") {
                ForEach(amounts, id: \.self) { amount in
                    HStack {
                        Text("\(amount as NSDecimalNumber)")
                            .font(.lanaCaption.monospaced())
                            .foregroundStyle(Color.lanaTertiaryText)
                        Spacer()
                        Text(CurrencyFormatter.usd.string(from: amount))
                            .font(.lanaBody)
                    }
                }
            }
            Section("Compact (sin .00 cuando es entero)") {
                Text(CurrencyFormatter.mxn.compactString(from: 12_345))
                Text(CurrencyFormatter.mxn.compactString(from: 12_345.67))
            }
            Section("Redacted (modo ocultar montos)") {
                Text(CurrencyFormatter.mxn.redactedString(from: 12_345.67))
            }
        }
        .navigationTitle("CurrencyFormatter")
    }
}

#Preview {
    ComponentGallery()
}
#endif
