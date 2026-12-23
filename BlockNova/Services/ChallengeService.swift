// Game Center meydan okumaları (iOS 26+). Arkadaş seçimi, süre ve sonuçlar Apple'ın ekranlarındadır.

import GameKit
import Observation
import OSLog

@Observable
final class ChallengeService {
    static let challengeID = "com.novablock.challenge.endless"

    static var isSupported: Bool {
        if #available(iOS 26, *) { true } else { false }
    }

    /// Games uygulamasında "Oyna" denince çağrılır.
    @ObservationIgnored var onPlayRequest: (() -> Void)?
    private(set) var hasActiveChallenge = false

    /// iOS 26 altında bu tür yoktur; bu yüzden AnyObject olarak tutulur.
    @ObservationIgnored private var listener: AnyObject?
    @ObservationIgnored private let logger = Logger(subsystem: "BlockNova", category: "Challenge")

    /// Aynı dinleyiciyi iki kez kaydetmek tanımsız davranıştır; bu yüzden ikinci çağrı yok sayılır.
    func startListening() {
        guard #available(iOS 26, *), listener == nil else { return }
        let listener = ChallengeLinkListener { [weak self] in self?.onPlayRequest?() }
        self.listener = listener
        GKLocalPlayer.local.register(listener)
    }

    func refresh() async {
        guard #available(iOS 26, *) else { return }
        do {
            let challenge = try await GKChallengeDefinition.all.first { $0.identifier == Self.challengeID }
            hasActiveChallenge = try await challenge?.hasActiveChallenges ?? false
        } catch {
            hasActiveChallenge = false
            logger.info("Meydan okumalar alınamadı: \(error.localizedDescription)")
        }
    }

    func showCreator() {
        guard #available(iOS 26, *) else { return }
        GKAccessPoint.shared.trigger(challengeDefinitionID: Self.challengeID) { @Sendable in }
    }
}

/// Games uygulamasındaki "Oyna" bağlantısını yakalar.
@available(iOS 26, *)
nonisolated private final class ChallengeLinkListener: NSObject, GKLocalPlayerListener {
    private static let activityID = "com.novablock.activity.challenge"
    private let onPlay: @MainActor @Sendable () -> Void

    init(onPlay: @escaping @MainActor @Sendable () -> Void) {
        self.onPlay = onPlay
    }

    func player(
        _ player: GKPlayer,
        wantsToPlay activity: GKGameActivity,
        completionHandler: @escaping (Bool) -> Void
    ) {
        let isOurs = activity.activityDefinition.identifier == Self.activityID
        if isOurs { Task { @MainActor [onPlay] in onPlay() } }
        completionHandler(isOurs)
    }
}
