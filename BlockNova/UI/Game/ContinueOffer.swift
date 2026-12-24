/// Oyun sonu kartındaki "Devam et" düğmesinin durumu.
enum ContinueOffer: Equatable {
    case useLives(cost: Int, owned: Int)
    /// Canlar yetmiyor; fiyat yalnızca eksik canlar içindir.
    case buy(price: String, cost: Int, owned: Int)
    case purchasing
    /// Ebeveyn onayı bekleniyor.
    case awaitingApproval

    var title: String {
        switch self {
        case .useLives(let cost, _): "Devam et · \(cost) can"
        case .buy(let price, _, _): "Devam et · \(price)"
        // Yerinde bekleme göstergesi döner.
        case .purchasing: ""
        case .awaitingApproval: "Onay bekleniyor"
        }
    }

    var detail: String? {
        switch self {
        case .useLives(_, let owned): "\(owned) canın var"
        case .buy(_, let cost, 0): "\(cost) can gerekir"
        case .buy(_, let cost, let owned): "\(cost) can gerekir, \(owned) canın var"
        case .purchasing, .awaitingApproval: nil
        }
    }

    var isAvailable: Bool {
        switch self {
        case .useLives, .buy: true
        case .purchasing, .awaitingApproval: false
        }
    }
}
