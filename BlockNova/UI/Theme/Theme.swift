// Oyunun görünümü. Tema yalnızca görseldir; kuralları, skoru ve kaydı etkilemez.
//
// Yeni tema: ID'ye ekle, aşağıda ya da Theme+Fan.swift içinde tanımla. Derleyici çizim ve efekt dosyalarında eksik kalan yerleri gösterir.

import SwiftUI
import UIKit

nonisolated struct Theme: Identifiable, Equatable, Sendable {
    /// rawValue ayarlara yazılır; adları değiştirmek oyuncunun seçimini sıfırlar.
    enum ID: String, CaseIterable, Sendable {
        case nova, jole, kristal, aslan, kartal, kanarya, firtina
    }

    let id: ID
    let name: String
    let tagline: String
    let isLight: Bool

    /// Blok renkleri; `colorIndex(for:)` bu diziyi gösterir.
    let palette: [UIColor]
    let ink: UIColor
    let soft: UIColor
    let accent: UIColor
    /// Bilgi hapları ve ayar kartları.
    let panel: UIColor
    let background: [UIColor]
    let card: [UIColor]
    let cardBorder: UIColor
    let cardRadius: CGFloat
    let buttonInk: UIColor

    /// 2, 3 ve 4+ çizgi birden kırılınca çıkan yazılar.
    let comboWords: [String]

    static func == (lhs: Theme, rhs: Theme) -> Bool { lhs.id == rhs.id }

    static let all = ID.allCases.map(Theme.with)

    static func with(_ id: ID) -> Theme {
        switch id {
        case .nova: nova
        case .jole: jole
        case .kristal: kristal
        case .aslan: aslan
        case .kartal: kartal
        case .kanarya: kanarya
        case .firtina: firtina
        }
    }

    func comboWord(lineCount: Int) -> String? {
        lineCount < 2 ? nil : comboWords[min(lineCount - 2, comboWords.count - 1)]
    }
}

nonisolated extension Theme {
    static let nova = Theme(
        id: .nova, name: "Nova", tagline: "Uzayda yanan yıldızlar", isLight: false,
        palette: [0xFF5A5F, 0xFF9A3D, 0xFFE45C, 0x54F0A4, 0x45C4FF, 0x8D7BFF, 0xFF6BD6].map { UIColor(hex: $0) },
        ink: UIColor(hex: 0xFFF4E6), soft: UIColor(hex: 0xB9A3D6), accent: UIColor(hex: 0xFFB347),
        panel: UIColor.white.withAlphaComponent(0.11),
        background: [0x12072B, 0x2B0F4F, 0x160A33].map { UIColor(hex: $0) },
        card: [0x371463, 0x180A38].map { UIColor(hex: $0) },
        cardBorder: UIColor(hex: 0xFFB347), cardRadius: 36, buttonInk: UIColor(hex: 0x2B0A24),
        comboWords: ["ÇİFT!", "ÜÇLÜ!", "NOVA!"]
    )

    static let jole = Theme(
        id: .jole, name: "Jöle", tagline: "Yumuşak ve neşeli", isLight: true,
        palette: [0xFF5470, 0xFF9433, 0xFFCB2E, 0x4FCB5C, 0x2FB0F5, 0x8A66F0, 0xFF77C4].map { UIColor(hex: $0) },
        ink: UIColor(hex: 0x3B2A6B), soft: UIColor(hex: 0x6C5A9E), accent: UIColor(hex: 0xFF5470),
        panel: UIColor.white.withAlphaComponent(0.79),
        background: [0x7FD6FF, 0xC9EFFF, 0xFFF0CF].map { UIColor(hex: $0) },
        card: [.white, .white],
        cardBorder: UIColor(hex: 0xFFD6E6), cardRadius: 36, buttonInk: .white,
        comboWords: ["TATLI!", "ŞAHANE!", "ŞEKER YAĞMURU!"]
    )

    static let kristal = Theme(
        id: .kristal, name: "Kristal", tagline: "Kesme taş ve pirinç", isLight: false,
        palette: [0xE8284A, 0xF0861C, 0xF6CF3C, 0x14AD6A, 0x2A6BE6, 0x9445DD, 0x35C9D4].map { UIColor(hex: $0) },
        ink: UIColor(hex: 0xFFE9BF), soft: UIColor(hex: 0xD9A58F), accent: UIColor(hex: 0xF3C969),
        panel: UIColor.white.withAlphaComponent(0.11),
        background: [0x5C1230, 0x3E0A22, 0x280515].map { UIColor(hex: $0) },
        card: [0x6A1838, 0x3A0A20].map { UIColor(hex: $0) },
        cardBorder: UIColor(hex: 0xF3C969), cardRadius: 14, buttonInk: UIColor(hex: 0x46091F),
        comboWords: ["PARLAK!", "GÖZ ALICI!", "HAZİNE!"]
    )
}

// MARK: - Blok renkleri

nonisolated extension Theme {
    func color(for type: BlockShapeType) -> UIColor { palette[Self.colorIndex(for: type)] }

    static func colorIndex(for type: BlockShapeType) -> Int {
        switch type {
        case .single, .square3x3, .lShape4, .vertical5, .tUp, .bigCornerBottomRight: 0
        case .horizontal2, .rect3x2, .square4x4, .miniLUp, .lFlat, .tDown, .diagonal3Up: 1
        case .singleGold, .horizontal3, .rect2x3, .rect4x3, .jFlat, .bigCornerTopLeft: 2
        case .vertical2, .vertical4, .jShape4, .sShape, .sVertical, .bigCornerTopRight, .diagonal2Down: 3
        case .horizontal4, .horizontal5, .vertical3, .jShape, .miniJ, .lFlatDown, .tLeft, .bigCornerBottomLeft: 4
        case .square2x2, .rect3x4, .lShapeUp, .cornerShape, .zShape, .zVertical, .jFlatDown, .diagonal3Down: 5
        case .lShape, .miniL, .lShapeUpLeft, .tRight, .diagonal2Up: 6
        }
    }
}

// MARK: - Yazı tipi

nonisolated extension Theme {
    enum TextWeight: Sendable { case display, body }

    func uiFont(_ size: CGFloat, _ weight: TextWeight = .display) -> UIFont {
        switch id {
        case .nova:
            .systemFont(ofSize: size, weight: weight == .display ? .black : .semibold, width: .expanded)
        case .jole:
            .system(size, weight: weight == .display ? .heavy : .semibold, design: .rounded)
        case .kristal:
            .system(size, weight: weight == .display ? .heavy : .semibold, design: .serif)
        case .aslan:
            .named(weight == .display ? "Superclarendon-Black" : "Superclarendon-Bold", size)
        case .kartal:
            .systemFont(ofSize: size, weight: weight == .display ? .black : .bold, width: weight == .display ? .compressed : .condensed)
        case .kanarya:
            .named(weight == .display ? "AvenirNext-Heavy" : "AvenirNext-Bold", size)
        case .firtina:
            .named(weight == .display ? "GillSans-UltraBold" : "GillSans-Bold", size)
        }
    }

    func font(_ size: CGFloat, _ weight: TextWeight = .display) -> Font { Font(uiFont(size, weight)) }
}

nonisolated private extension UIFont {
    /// iOS'la gelen yazı tipi.
    static func named(_ name: String, _ size: CGFloat) -> UIFont {
        UIFont(name: name, size: size) ?? .systemFont(ofSize: size, weight: .black)
    }

    static func system(_ size: CGFloat, weight: UIFont.Weight, design: UIFontDescriptor.SystemDesign) -> UIFont {
        let base = UIFont.systemFont(ofSize: size, weight: weight)
        return base.fontDescriptor.withDesign(design).map { UIFont(descriptor: $0, size: size) } ?? base
    }
}

// MARK: - Renk yardımcıları

nonisolated extension UIColor {
    convenience init(hex: UInt32) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }

    func mixed(with other: UIColor, _ amount: CGFloat) -> UIColor {
        var a = (r: CGFloat(0), g: CGFloat(0), b: CGFloat(0), a: CGFloat(0))
        var b = a
        getRed(&a.r, green: &a.g, blue: &a.b, alpha: &a.a)
        other.getRed(&b.r, green: &b.g, blue: &b.b, alpha: &b.a)
        return UIColor(
            red: a.r + (b.r - a.r) * amount,
            green: a.g + (b.g - a.g) * amount,
            blue: a.b + (b.b - a.b) * amount,
            alpha: a.a + (b.a - a.a) * amount
        )
    }
}

// MARK: - SwiftUI

extension EnvironmentValues {
    @Entry var theme: Theme = .nova
}

extension Color {
    init(_ keyPath: KeyPath<Theme, UIColor>, of theme: Theme) { self.init(uiColor: theme[keyPath: keyPath]) }
}
