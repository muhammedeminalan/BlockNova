// Düello daveti: gönderme, kabul etme. Arkadaş seçimi Apple'ın ekranındadır.

import GameKit
import OSLog

final class MatchmakingService: NSObject {
    var onMatch: ((any DuelTransport) -> Void)?
    /// Oyuncu zaten düellodaysa yeni davet açılmaz.
    var canAcceptInvite: () -> Bool = { true }

    private var isListening = false
    private let logger = Logger(subsystem: "BlockNova", category: "Matchmaking")

    /// Aynı dinleyiciyi iki kez kaydetmek tanımsız davranıştır.
    func startListening() {
        guard !isListening else { return }
        isListening = true
        GKLocalPlayer.local.register(self)
    }

    /// Hesapta çok oyunculu oyunlar kapalıysa false döner.
    func showInviter(recipients: [GKPlayer]? = nil) -> Bool {
        guard !GKLocalPlayer.local.isMultiplayerGamingRestricted else { return false }
        let request = GKMatchRequest()
        request.minPlayers = 2
        request.maxPlayers = 2
        request.recipients = recipients
        request.inviteMessage = "BlockNova'da 1v1 düelloya var mısın?"
        guard let controller = GKMatchmakerViewController(matchRequest: request) else { return false }
        controller.matchmakingMode = .inviteOnly
        present(controller)
        return true
    }

    private func present(_ controller: GKMatchmakerViewController) {
        controller.matchmakerDelegate = self
        UIApplication.shared.topViewController?.present(controller, animated: true)
    }
}

extension MatchmakingService: GKLocalPlayerListener {
    nonisolated func player(_ player: GKPlayer, didAccept invite: GKInvite) {
        nonisolated(unsafe) let invite = invite
        DispatchQueue.main.async {
            MainActor.assumeIsolated {
                guard self.canAcceptInvite(), let controller = GKMatchmakerViewController(invite: invite) else { return }
                self.present(controller)
            }
        }
    }

    /// Davet Game Center uygulamasından başlatıldı.
    nonisolated func player(_ player: GKPlayer, didRequestMatchWithRecipients recipients: [GKPlayer]) {
        nonisolated(unsafe) let recipients = recipients
        DispatchQueue.main.async {
            MainActor.assumeIsolated {
                guard self.canAcceptInvite() else { return }
                _ = self.showInviter(recipients: recipients)
            }
        }
    }
}

extension MatchmakingService: GKMatchmakerViewControllerDelegate {
    func matchmakerViewControllerWasCancelled(_ viewController: GKMatchmakerViewController) {
        viewController.dismiss(animated: true)
    }

    func matchmakerViewController(_ viewController: GKMatchmakerViewController, didFailWithError error: any Error) {
        logger.error("Eşleşme kurulamadı: \(error.localizedDescription)")
        viewController.dismiss(animated: true)
    }

    func matchmakerViewController(_ viewController: GKMatchmakerViewController, didFind match: GKMatch) {
        // Taşıyıcı hemen kurulur: kapanma animasyonu sürerken gelen mesajlar kaçmasın.
        let transport = GameKitDuelTransport(match: match)
        onMatch?(transport)
        viewController.dismiss(animated: true)
    }
}
