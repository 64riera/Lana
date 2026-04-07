//
//  HapticManager.swift
//  Lana
//
//  Wrapper centralizado de feedback háptico. Toda la app debe pasar
//  por aquí para que sea trivial silenciar los hápticos a futuro
//  (settings: "vibrations off", modo bajo consumo, etc.).
//
//  Patrón: singleton @MainActor. Los generadores de UIKit deben
//  vivir en main thread, así que la clase entera se aísla ahí y
//  podemos llamarla desde cualquier vista SwiftUI sin fricciones.
//
//  Uso:
//      HapticManager.shared.impact(.light)
//      HapticManager.shared.success()
//      HapticManager.shared.selectionChanged()
//

import UIKit

@MainActor
final class HapticManager {
    static let shared = HapticManager()

    // Generadores precargados — preparar y reutilizar es más eficiente
    // que crear uno nuevo en cada toque.
    private let lightImpact = UIImpactFeedbackGenerator(style: .light)
    private let mediumImpact = UIImpactFeedbackGenerator(style: .medium)
    private let heavyImpact = UIImpactFeedbackGenerator(style: .heavy)
    private let softImpact = UIImpactFeedbackGenerator(style: .soft)
    private let rigidImpact = UIImpactFeedbackGenerator(style: .rigid)
    private let notification = UINotificationFeedbackGenerator()
    private let selection = UISelectionFeedbackGenerator()

    private init() {}

    /// Impacto físico (botones, swipes confirmados).
    func impact(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .light) {
        switch style {
        case .light:
            lightImpact.impactOccurred()
        case .medium:
            mediumImpact.impactOccurred()
        case .heavy:
            heavyImpact.impactOccurred()
        case .soft:
            softImpact.impactOccurred()
        case .rigid:
            rigidImpact.impactOccurred()
        @unknown default:
            lightImpact.impactOccurred()
        }
    }

    /// Éxito (transacción guardada, meta alcanzada).
    func success() {
        notification.notificationOccurred(.success)
    }

    /// Advertencia (presupuesto al límite).
    func warning() {
        notification.notificationOccurred(.warning)
    }

    /// Error (validación fallida).
    func error() {
        notification.notificationOccurred(.error)
    }

    /// Cambio de selección (categorías, segmentos, picker).
    func selectionChanged() {
        selection.selectionChanged()
    }

    /// Pre-prepara los generadores. Llamar antes de una secuencia de
    /// hápticos previsible (ej. al abrir un sheet de captura).
    func prepare() {
        lightImpact.prepare()
        mediumImpact.prepare()
        notification.prepare()
        selection.prepare()
    }
}
