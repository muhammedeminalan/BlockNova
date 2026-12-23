// Temanın ses efektleri ve arka plan müziği. Dosyaları Tools/generate_sounds.py üretir.
//
// Ses donanımı ilk çalışta onlarca milisaniye bekletebilir. Bu yüzden bütün AVAudioPlayer işleri
// AudioEngine'in kendi kuyruğunda yapılır; ana iş parçacığında yapılırsa sürükleme takılır.

import AVFoundation
import OSLog

final class SoundPlayer {
    /// rawValue dosya adının ikinci yarısıdır: "nova-clear.wav".
    nonisolated enum Effect: String, CaseIterable, Sendable {
        case tap, pick, place, invalid, clear, combo, record
        case gameOver = "over"
    }

    static let shared = SoundPlayer()

    private let settings: SettingsManager
    private let engine = AudioEngine()
    private var theme: Theme?
    private var isActive = false

    private init(settings: SettingsManager = .shared) {
        self.settings = settings
    }

    static func url(_ effect: Effect, theme: Theme) -> URL? {
        Bundle.main.url(forResource: "\(theme.id.rawValue)-\(effect.rawValue)", withExtension: "wav")
    }

    static func musicURL(theme: Theme) -> URL? {
        Bundle.main.url(forResource: "\(theme.id.rawValue)-music", withExtension: "wav")
    }

    func use(_ newTheme: Theme) {
        guard newTheme != theme else { return }
        theme = newTheme
        let effects = Dictionary(uniqueKeysWithValues: Effect.allCases.compactMap { effect in
            Self.url(effect, theme: newTheme).map { (effect, $0) }
        })
        let music = Self.musicURL(theme: newTheme)
        Task { [engine] in await engine.load(effects: effects, music: music) }
        updateMusic()
    }

    func play(_ effect: Effect) {
        guard settings.isSoundEnabled else { return }
        Task { [engine] in await engine.play(effect) }
    }

    func setActive(_ active: Bool) {
        isActive = active
        updateMusic()
    }

    /// Oyuncu kendi müziğini dinliyorsa oyununki susar.
    func updateMusic() {
        let wanted = settings.isMusicEnabled && isActive
        Task { [engine] in await engine.setMusicPlaying(wanted) }
    }

    /// Başka uygulamanın sesi başlayıp bittikçe müziği susturur, geri açar.
    func observeOtherAudio() async {
        let changes = NotificationCenter.default
            .notifications(named: AVAudioSession.silenceSecondaryAudioHintNotification)
            .map { _ in () }
        for await _ in changes { updateMusic() }
    }
}

private actor AudioEngine {
    private static let effectVolume: Float = 0.8
    private static let musicVolume: Float = 0.3
    /// Aynı efekt üst üste gelince öncekini kesmesin.
    private static let maxVoices = 4

    private let queue = DispatchSerialQueue(label: "BlockNova.audio", qos: .userInteractive)
    nonisolated var unownedExecutor: UnownedSerialExecutor { queue.asUnownedSerialExecutor() }

    private let logger = Logger(subsystem: "BlockNova", category: "Sound")
    private var effects: [SoundPlayer.Effect: [AVAudioPlayer]] = [:]
    private var music: AVAudioPlayer?

    func load(effects urls: [SoundPlayer.Effect: URL], music musicURL: URL?) {
        // Kullanıcının müziği kesilmesin; sessiz anahtarına uyulsun.
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.ambient, options: .mixWithOthers)
        try? session.setActive(true)

        effects = urls.mapValues { url in [makePlayer(url, volume: Self.effectVolume)].compactMap(\.self) }
        music?.stop()
        music = musicURL.flatMap { makePlayer($0, volume: 0) }
        music?.numberOfLoops = -1
    }

    func play(_ effect: SoundPlayer.Effect) {
        guard let voices = effects[effect] else { return }
        if let idle = voices.first(where: { !$0.isPlaying }) {
            idle.play()
        } else if voices.count < Self.maxVoices, let url = voices.first?.url,
                  let extra = makePlayer(url, volume: Self.effectVolume) {
            effects[effect]?.append(extra)
            extra.play()
        }
    }

    func setMusicPlaying(_ wanted: Bool) {
        guard let music else { return }
        guard wanted, !AVAudioSession.sharedInstance().secondaryAudioShouldBeSilencedHint else {
            music.pause()
            return
        }
        guard !music.isPlaying else { return }
        music.volume = 0
        music.play()
        music.setVolume(Self.musicVolume, fadeDuration: 1.2)
    }

    private func makePlayer(_ url: URL, volume: Float) -> AVAudioPlayer? {
        do {
            let player = try AVAudioPlayer(contentsOf: url)
            player.volume = volume
            player.prepareToPlay()
            return player
        } catch {
            logger.error("Ses açılamadı: \(url.lastPathComponent) \(error.localizedDescription)")
            return nil
        }
    }
}

/// Düğmelerin ortak tepkisi: titreşim ve tıklama sesi.
enum TapFeedback {
    static func play(_ impact: HapticManager.Impact = .light) {
        HapticManager.impact(impact)
        SoundPlayer.shared.play(.tap)
    }
}
