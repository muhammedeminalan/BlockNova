// Satın alınan devam haklarının defteri. Her hak, Apple'ın işlem numarasıyla tutulur.
//
// Kullanılan numara silinmez: Apple aynı işlemi yeniden gönderebilir ve o zaman ikinci bir hak doğmamalıdır.

import Foundation
import Observation

@Observable
final class ContinueCredits {
    static let key = "BlockNova_ContinueCredits"

    private enum State: String {
        case unused, used, revoked
    }

    private var states: [String: State]
    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let saved = defaults.dictionary(forKey: Self.key) as? [String: String] ?? [:]
        states = saved.compactMapValues(State.init)
    }

    var available: Int { states.values.count { $0 == .unused } }

    /// Sıradaki kullanılmamış hak.
    var next: String? { states.filter { $0.value == .unused }.keys.min() }

    func grant(_ id: String) {
        if states[id] == nil { set(.unused, for: id) }
    }

    func markUsed(_ id: String) {
        if states[id] != .used { set(.used, for: id) }
    }

    /// İade. Kullanılmış hak geri alınmaz.
    func revoke(_ id: String) {
        if states[id] != .used { set(.revoked, for: id) }
    }

    private func set(_ state: State, for id: String) {
        states[id] = state
        defaults.set(states.mapValues(\.rawValue), forKey: Self.key)
    }
}
