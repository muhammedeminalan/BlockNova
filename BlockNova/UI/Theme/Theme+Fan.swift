// Aslan, Kartal, Kanarya ve Fırtına temaları.
//
// Çizimler özgündür. Kulüp adı, arması, sloganı ya da marşı eklenmez; bunlar tescilli marka ve telifli eserdir.

import UIKit

nonisolated extension Theme {
    static let aslan = Theme(
        id: .aslan, name: "Aslan", tagline: "Meşaleli gece, pençe izleri", isLight: false,
        palette: [0xC8102E, 0xFDB913, 0xE4002B, 0xFF8A1C, 0x8F0A22, 0xFDB913, 0xFFD862].map { UIColor(hex: $0) },
        ink: UIColor(hex: 0xFFF3D6), soft: UIColor(hex: 0xF0B59A), accent: UIColor(hex: 0xFDB913),
        panel: UIColor.white.withAlphaComponent(0.12),
        background: [0x4A0614, 0x8A0B25, 0x2B030B].map { UIColor(hex: $0) },
        card: [0x8A0C24, 0x3D0410].map { UIColor(hex: $0) },
        cardBorder: UIColor(hex: 0xFDB913), cardRadius: 18, buttonInk: UIColor(hex: 0x7A0A1E),
        comboWords: ["PENÇE!", "KÜKRE!", "ASLAN GİBİ!"]
    )

    static let kartal = Theme(
        id: .kartal, name: "Kartal", tagline: "Karlı zirve, uçuşan tüyler", isLight: true,
        palette: [0x17171A, 0xFFFFFF, 0x3B3C43, 0x17171A, 0xA9ABB4, 0xD5122C, 0xFFFFFF].map { UIColor(hex: $0) },
        ink: UIColor(hex: 0x111114), soft: UIColor(hex: 0x5D5F69), accent: UIColor(hex: 0xD5122C),
        panel: UIColor.white.withAlphaComponent(0.85),
        background: [0xFBFBFD, 0xE4E5EA, 0xC6C8D0].map { UIColor(hex: $0) },
        card: [0xFFFFFF, 0xECECF0].map { UIColor(hex: $0) },
        cardBorder: UIColor(hex: 0x17171A), cardRadius: 8, buttonInk: .white,
        comboWords: ["SÜZÜL!", "KANAT!", "YÜKSEK UÇ!"]
    )

    static let kanarya = Theme(
        id: .kanarya, name: "Kanarya", tagline: "Güneşli gün, neşeli kuşlar", isLight: true,
        palette: [0xFFE100, 0x2F6BFF, 0xFFFFFF, 0xFFE100, 0xFFB000, 0x6FB6FF, 0xFFE100].map { UIColor(hex: $0) },
        ink: UIColor(hex: 0x0A1F4D), soft: UIColor(hex: 0x3F5689), accent: UIColor(hex: 0x12389C),
        panel: UIColor.white.withAlphaComponent(0.72),
        background: [0xFFF04A, 0xFFDF1A, 0xFFC21A].map { UIColor(hex: $0) },
        card: [0xFFFFFF, 0xFFF4B0].map { UIColor(hex: $0) },
        cardBorder: UIColor(hex: 0x12389C), cardRadius: 34, buttonInk: UIColor(hex: 0xFFE100),
        comboWords: ["CİK CİK!", "ŞAKI!", "BAYRAM!"]
    )

    static let firtina = Theme(
        id: .firtina, name: "Fırtına", tagline: "Dalgalar, şimşek ve hamsiler", isLight: false,
        palette: [0x9C1B3F, 0x3FB4E8, 0x7A1230, 0x1F6FB5, 0xEAF6FC, 0xC93A62, 0x74D3F2].map { UIColor(hex: $0) },
        ink: UIColor(hex: 0xEEF8FF), soft: UIColor(hex: 0xA9C8DD), accent: UIColor(hex: 0x6FD0F7),
        panel: UIColor.white.withAlphaComponent(0.14),
        background: [0x4B0D26, 0x3A1F45, 0x1D4A73, 0x0C3557].map { UIColor(hex: $0) },
        card: [0x6D1231, 0x12304F].map { UIColor(hex: $0) },
        cardBorder: UIColor(hex: 0x6FD0F7), cardRadius: 22, buttonInk: .white,
        comboWords: ["DALGA!", "ŞİMŞEK!", "FIRTINA!"]
    )

    /// Oyun bitince ekranı örten perde.
    var veil: UIColor {
        switch id {
        case .nova, .kristal: UIColor.black.withAlphaComponent(0.7)
        case .jole: UIColor(red: 0.35, green: 0.27, blue: 0.67, alpha: 0.5)
        case .aslan: UIColor(hex: 0x140005).withAlphaComponent(0.72)
        case .kartal: UIColor(hex: 0x0E0E12).withAlphaComponent(0.55)
        case .kanarya: UIColor(hex: 0x081846).withAlphaComponent(0.55)
        case .firtina: UIColor(hex: 0x040C1A).withAlphaComponent(0.7)
        }
    }

    /// İki renkli blokların ikinci rengi; nil ise blok tek renktir.
    func secondColor(_ index: Int) -> UIColor? {
        let hexes: [UInt32?] = switch id {
        case .nova, .jole, .kristal: []
        case .aslan: [0xFDB913, nil, nil, nil, nil, 0xC8102E, nil]
        case .kartal: [nil, nil, nil, 0xFFFFFF, nil, nil, 0x17171A]
        case .kanarya: [nil, nil, nil, 0x1746B8, nil, nil, 0x1746B8]
        case .firtina: [0x4FC1F0, 0x8A1637, 0xC93A62, 0x74D3F2, 0x3FB4E8, 0xF3A5BB, 0x1F6FB5]
        }
        return hexes.indices.contains(index) ? hexes[index].map { UIColor(hex: $0) } : nil
    }
}
