// Düello sunucusuna WebSocket bağlantısı. Kopunca kendisi yeniden bağlanmaz; ona RoomMatch karar verir.

import Foundation
import OSLog

final class RoomSocket: RoomConnector {
    static let serverURL = URL(string: "wss://blocknova-server.onrender.com/v1/duel")!

    private let url: URL
    private let session: URLSession

    init(url: URL = serverURL) {
        self.url = url
        let configuration = URLSessionConfiguration.ephemeral
        configuration.waitsForConnectivity = false
        session = URLSession(configuration: configuration)
    }

    func open(onEvent: @escaping (RoomConnectionEvent) -> Void) -> any RoomConnection {
        let link = RoomSocketLink(task: session.webSocketTask(with: url), onEvent: onEvent)
        link.start()
        return link
    }
}

private final class RoomSocketLink: NSObject, RoomConnection {
    /// Bu sürede açılmayan bağlantıdan vazgeçilir. Oyunda kopan oyuncunun dönmek için 10 saniyesi var.
    private static let openLimit: Duration = .seconds(6)
    /// Sunucu da bizi yoklar; bu, ağ sessizce kesildiğinde telefonun da anlaması içindir.
    private static let pingInterval: Duration = .seconds(5)

    private let task: URLSessionWebSocketTask
    private let onEvent: (RoomConnectionEvent) -> Void
    private let logger = Logger(subsystem: "BlockNova", category: "RoomSocket")

    private var isOpen = false
    private var isClosed = false
    private var isWaitingForPong = false
    /// Henüz yola çıkmamış mesajlar. Kapatmadan önce beklenir; yoksa "çıkıyorum" mesajı kaybolur.
    private var pendingSends = 0
    private var isClosing = false

    init(task: URLSessionWebSocketTask, onEvent: @escaping (RoomConnectionEvent) -> Void) {
        self.task = task
        self.onEvent = onEvent
    }

    func start() {
        task.delegate = self
        task.resume()
        Task { await receive() }
        Task { await watch() }
    }

    func send(_ text: String) {
        guard !isClosed, !isClosing else { return }
        pendingSends += 1
        // Gönderme hatası ayrıca işlenmez: bağlantı koptuysa `receive` da hata verir.
        task.send(.string(text)) { @Sendable [weak self] _ in
            Task { @MainActor in self?.didSend() }
        }
    }

    func close() {
        guard !isClosing else { return }
        isClosing = true
        closeIfSent()
        // Ağ yoksa mesaj hiç gitmez; bağlantı yine de açık kalmasın.
        Task {
            try? await Task.sleep(for: .seconds(2))
            task.cancel(with: .normalClosure, reason: nil)
        }
    }

    private func didSend() {
        pendingSends -= 1
        closeIfSent()
    }

    private func closeIfSent() {
        if isClosing, pendingSends == 0 { task.cancel(with: .normalClosure, reason: nil) }
    }

    /// Mesajları geldikleri sırayla iletir. Bağlantı nasıl biterse bitsin buradan çıkılır.
    private func receive() async {
        do {
            while true {
                if case .string(let text) = try await task.receive() { onEvent(.message(text)) }
            }
        } catch {
            if !isClosing { logger.info("Bağlantı koptu: \(error.localizedDescription)") }
            isClosed = true
            onEvent(.closed)
        }
    }

    private func watch() async {
        try? await Task.sleep(for: Self.openLimit)
        if !isOpen { return task.cancel() }
        while !isClosed {
            // Son yoklamanın cevabı hâlâ gelmediyse ağ gitmiştir.
            if isWaitingForPong { return task.cancel() }
            isWaitingForPong = true
            task.sendPing { @Sendable [weak self] error in
                guard error == nil else { return }
                Task { @MainActor in self?.isWaitingForPong = false }
            }
            try? await Task.sleep(for: Self.pingInterval)
        }
    }

    private func didOpen() {
        guard !isClosed, !isOpen else { return }
        isOpen = true
        onEvent(.opened)
    }
}

extension RoomSocketLink: URLSessionWebSocketDelegate {
    nonisolated func urlSession(
        _ session: URLSession, webSocketTask: URLSessionWebSocketTask, didOpenWithProtocol protocol: String?
    ) {
        Task { @MainActor in self.didOpen() }
    }
}
