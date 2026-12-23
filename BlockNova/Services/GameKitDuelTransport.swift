// Düello mesajlarını GKMatch üzerinden taşır.

import GameKit
import OSLog

final class GameKitDuelTransport: NSObject, DuelTransport {
    let opponentName: String
    var onEvent: ((DuelTransportEvent) -> Void)?

    private let match: GKMatch
    private let logger = Logger(subsystem: "BlockNova", category: "Duel")

    var isConnected: Bool { match.expectedPlayerCount == 0 && !match.players.isEmpty }

    init(match: GKMatch) {
        self.match = match
        opponentName = match.players.first?.displayName ?? "Rakip"
        super.init()
        // `delegate` zayıf tutulur; bu nesneyi DuelMatch yaşatır.
        match.delegate = self
    }

    func send(_ message: DuelMessage) {
        do {
            try match.sendData(toAllPlayers: message.encoded(), with: .reliable)
        } catch {
            logger.info("Mesaj gönderilemedi: \(error.localizedDescription)")
        }
    }

    func close() {
        // Hemen koparsa son mesaj (çıkış ya da sürüm bilgisi) yola çıkmadan kaybolur.
        Task { [match] in
            try? await Task.sleep(for: .milliseconds(500))
            match.delegate = nil
            match.disconnect()
        }
    }

    /// GameKit başka thread'den çağırabilir. Ana kuyruk sırayı korur; ayrı Task'lar korumayabilir.
    nonisolated private func deliver(_ event: DuelTransportEvent) {
        DispatchQueue.main.async { [weak self] in
            MainActor.assumeIsolated { self?.onEvent?(event) }
        }
    }
}

extension GameKitDuelTransport: GKMatchDelegate {
    nonisolated func match(_ match: GKMatch, didReceive data: Data, fromRemotePlayer player: GKPlayer) {
        guard let message = DuelMessage(data: data) else { return }
        deliver(.message(message))
    }

    nonisolated func match(_ match: GKMatch, player: GKPlayer, didChange state: GKPlayerConnectionState) {
        switch state {
        case .connected: deliver(.connected)
        case .disconnected: deliver(.disconnected)
        default: break
        }
    }

    nonisolated func match(_ match: GKMatch, didFailWithError error: (any Error)?) {
        deliver(.disconnected)
    }

    nonisolated func match(_ match: GKMatch, shouldReinviteDisconnectedPlayer player: GKPlayer) -> Bool { true }
}
