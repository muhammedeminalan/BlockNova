// Game Center olmadan düello ekranını denemek için sahte rakip. Yayın sürümünde yoktur.
// Xcode: Scheme > Run > Arguments > Environment Variables > DUEL_DEMO = 1

#if DEBUG
import Foundation

enum DuelDemo {
    static var isRequested: Bool { ProcessInfo.processInfo.environment["DUEL_DEMO"] != nil }

    static func start() -> any DuelTransport {
        let (player, bot) = LoopbackDuelTransport.pair("Sen", "Robot Efe")
        Task { await play(bot) }
        return player
    }

    private static func play(_ transport: LoopbackDuelTransport) async {
        // Oyuncunun ekranı açılmadan gönderilen selam kaybolur; DuelMatch yeniden gönderir.
        let match = DuelMatch(transport: transport)
        var ticks = 0
        while transport.isConnected {
            match.tick()
            ticks += 1
            if match.phase == .playing, ticks.isMultiple(of: 14) { move(match) }
            if case .finished = match.phase, match.opponentWantsRematch { match.rematch() }
            try? await Task.sleep(for: .milliseconds(100))
        }
    }

    /// En çok çizgi kıran yeri seçer.
    private static func move(_ match: DuelMatch) {
        guard let session = match.session else { return }
        var best: (slot: Int, origin: GridPoint, lines: Int)?
        for (slot, type) in session.tray.enumerated() {
            guard let shape = type?.shape else { continue }
            for origin in GameBoard.allPoints where session.board.canPlace(shape, at: origin) {
                let lines = session.board.linesCompleted(byPlacing: shape, at: origin).count
                if lines > best?.lines ?? -1 { best = (slot, origin, lines) }
            }
        }
        guard let best, session.place(slot: best.slot, at: best.origin) != nil else { return }
        match.moveMade()
    }
}
#endif
