import UIKit

enum HapticManager {
    private static let light = UIImpactFeedbackGenerator(style: .light)
    private static let medium = UIImpactFeedbackGenerator(style: .medium)
    private static let heavy = UIImpactFeedbackGenerator(style: .heavy)
    private static let notifier = UINotificationFeedbackGenerator()

    enum Impact { case light, medium, heavy }

    /// İlk titreşim gecikmesin diye önceden uyandırır.
    static func prepare() {
        guard SettingsManager.shared.isHapticEnabled else { return }
        [light, medium, heavy].forEach { $0.prepare() }
    }

    static func impact(_ impact: Impact) {
        guard SettingsManager.shared.isHapticEnabled else { return }
        let generator = switch impact {
        case .light: light
        case .medium: medium
        case .heavy: heavy
        }
        generator.impactOccurred()
        generator.prepare()
    }

    static func notification(_ type: UINotificationFeedbackGenerator.FeedbackType) {
        guard SettingsManager.shared.isHapticEnabled else { return }
        notifier.notificationOccurred(type)
    }
}
