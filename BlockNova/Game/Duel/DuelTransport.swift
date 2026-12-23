/// Rakibe giden yol. Gerçekte GKMatch, testte bellektir.
protocol DuelTransport: AnyObject {
    var opponentName: String { get }
    var isConnected: Bool { get }
    var onEvent: ((DuelTransportEvent) -> Void)? { get set }
    /// Bağlantı yoksa mesaj sessizce düşer; DuelMatch gerekeni yeniden gönderir.
    func send(_ message: DuelMessage)
    func close()
}

enum DuelTransportEvent {
    case message(DuelMessage)
    case connected
    case disconnected
}

#if DEBUG
/// Aynı telefonda iki uç. Testler ve sahte rakip kullanır.
final class LoopbackDuelTransport: DuelTransport {
    let opponentName: String
    private(set) var isConnected = true
    var onEvent: ((DuelTransportEvent) -> Void)?
    private weak var peer: LoopbackDuelTransport?

    private init(opponentName: String) {
        self.opponentName = opponentName
    }

    static func pair(_ first: String = "Ada", _ second: String = "Efe") -> (LoopbackDuelTransport, LoopbackDuelTransport) {
        let a = LoopbackDuelTransport(opponentName: second)
        let b = LoopbackDuelTransport(opponentName: first)
        a.peer = b
        b.peer = a
        return (a, b)
    }

    func send(_ message: DuelMessage) {
        guard isConnected else { return }
        // Gerçekteki gibi veriye çevrilip çözülür.
        guard let data = try? message.encoded(), let copy = DuelMessage(data: data) else { return }
        peer?.onEvent?(.message(copy))
    }

    func close() { setConnected(false) }

    func setConnected(_ connected: Bool) {
        guard connected != isConnected else { return }
        isConnected = connected
        peer?.isConnected = connected
        onEvent?(connected ? .connected : .disconnected)
        peer?.onEvent?(connected ? .connected : .disconnected)
    }
}
#endif
