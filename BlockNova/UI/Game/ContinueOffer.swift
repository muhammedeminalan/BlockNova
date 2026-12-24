/// Oyun sonu kartındaki "Devam et" düğmesinin durumu.
enum ContinueOffer: Equatable {
    case buy(price: String)
    /// Daha önce ödenmiş, kullanılmamış hak.
    case credit(count: Int)
    case purchasing
    /// Ebeveyn onayı bekleniyor.
    case awaitingApproval

    var title: String {
        switch self {
        case .buy(let price): "Devam et · \(price)"
        case .credit, .purchasing: "Devam et"
        case .awaitingApproval: "Onay bekleniyor"
        }
    }

    var isAvailable: Bool {
        switch self {
        case .buy, .credit: true
        case .purchasing, .awaitingApproval: false
        }
    }
}
