/// Sunucuya açılmış bir bağlantı. Gerçekte `RoomSocket`, testte bellektir.
protocol RoomConnection: AnyObject {
    func send(_ text: String)
    /// Gönderilmiş mesajlar gittikten sonra kapatır.
    func close()
}

/// Bağlantı açar. Olaylar `open` döndükten sonra, ana iş parçacığında gelir.
protocol RoomConnector: AnyObject {
    func open(onEvent: @escaping (RoomConnectionEvent) -> Void) -> any RoomConnection
}

enum RoomConnectionEvent {
    case opened
    case message(String)
    /// Bir kez gelir; bağlantı hiç kurulamadıysa da gelir.
    case closed
}
