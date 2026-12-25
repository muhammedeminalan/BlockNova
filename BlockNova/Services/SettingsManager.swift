import Foundation
import Observation

@Observable
final class SettingsManager {
    static let shared = SettingsManager()

    static let themeKey = "theme"
    private static let soundKey = "isSoundEnabled"
    private static let musicKey = "isMusicEnabled"
    private static let hapticKey = "isHapticEnabled"
    private static let playerNameKey = "playerName"

    var theme: Theme {
        didSet { defaults.set(theme.id.rawValue, forKey: Self.themeKey) }
    }

    var isSoundEnabled: Bool {
        didSet { defaults.set(isSoundEnabled, forKey: Self.soundKey) }
    }

    var isMusicEnabled: Bool {
        didSet { defaults.set(isMusicEnabled, forKey: Self.musicKey) }
    }

    var isHapticEnabled: Bool {
        didSet { defaults.set(isHapticEnabled, forKey: Self.hapticKey) }
    }

    /// Oda kodlu düelloda rakibin gördüğü ad. Boşsa sunucu "Oyuncu" der.
    var playerName: String {
        didSet { defaults.set(playerName, forKey: Self.playerNameKey) }
    }

    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        defaults.register(defaults: [Self.soundKey: true, Self.musicKey: true, Self.hapticKey: true])
        isSoundEnabled = defaults.bool(forKey: Self.soundKey)
        isMusicEnabled = defaults.bool(forKey: Self.musicKey)
        isHapticEnabled = defaults.bool(forKey: Self.hapticKey)
        playerName = defaults.string(forKey: Self.playerNameKey) ?? ""
        // Seçim yoksa ya da kayıtlı tema artık yoksa Nova.
        theme = Theme.with(defaults.string(forKey: Self.themeKey).flatMap(Theme.ID.init) ?? .nova)
    }
}
