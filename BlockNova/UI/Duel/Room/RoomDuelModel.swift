// Oda kodlu düellonun ekran durumu: giriş ekranı mı açık, yoksa bir odada mıyız?

import Foundation
import Observation

@Observable
final class RoomDuelModel {
    static let maxNameLength = 20

    /// nil ise oda kurma ve koda katılma ekranı açıktır.
    private(set) var match: RoomMatch?
    /// Odaya girilemediyse sunucunun nedeni.
    private(set) var lobbyError: String?
    /// Hatadan sonra silinmez; oyuncu yanlış harfi düzeltir.
    private(set) var typedCode = ""

    var playerName: String {
        get { settings.playerName }
        set { settings.playerName = String(newValue.prefix(Self.maxNameLength)) }
    }

    let history: DuelHistoryStore

    @ObservationIgnored private let settings: SettingsManager
    @ObservationIgnored private let connector: any RoomConnector

    init(settings: SettingsManager, connector: any RoomConnector, history: DuelHistoryStore) {
        self.settings = settings
        self.connector = connector
        self.history = history
    }

    /// Süren bir maç ya da bekleyen bir oda var mı?
    var isBusy: Bool { match.map { !$0.isOver } ?? false }

    func createRoom() { begin(code: nil) }

    /// Kodu girmek kabul etmektir: son harfte kendiliğinden odaya girilir.
    func type(_ text: String) {
        let code = RoomCode.clean(text)
        guard code != typedCode else { return }
        typedCode = code
        lobbyError = nil
        joinTypedRoom()
    }

    func joinTypedRoom() {
        if typedCode.count == RoomCode.length { begin(code: typedCode) }
    }

    /// Oyun hiç başlamadan biten deneme giriş ekranına döner; oyuncu orada yeniden deneyebilir.
    func returnToLobbyIfFailed() {
        guard let match, match.round == 0, case .failed(let reason) = match.phase else { return }
        lobbyError = reason
        self.match = nil
    }

    /// Odadan çıkar; oyun sürüyorsa rakip kazanır.
    func leave() {
        match?.leave()
        match = nil
    }

    private func begin(code: String?) {
        guard match == nil else { return }
        lobbyError = nil
        let name = playerName.trimmingCharacters(in: .whitespacesAndNewlines)
        let match = RoomMatch(name: name, joinCode: code, connector: connector)
        match.onFinish = { [history, unowned match] in history.add($0, against: match.opponentName) }
        self.match = match
        match.start()
    }
}
