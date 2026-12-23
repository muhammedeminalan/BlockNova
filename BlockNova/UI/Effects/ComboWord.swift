// "NOVA!", "TATLI!", "HAZİNE!" gibi büyük yazılar. Her tema farklı çizer ve farklı sahneye çıkarır.

import SpriteKit

enum ComboWord {
    static let duration: TimeInterval = 1.35

    static func make(_ text: String, theme: Theme, size: CGFloat, maxWidth: CGFloat) -> SKNode {
        let fontSize = TextArt.fittedSize(text, theme: theme, size: size, maxWidth: maxWidth)
        let font = theme.uiFont(fontSize)
        let word = switch theme.id {
        case .nova: nova(text, font)
        case .jole: jole(text, font, theme)
        case .kristal: kristal(text, font)
        }
        word.run(.sequence([.wait(forDuration: duration - 0.25), .fadeOut(withDuration: 0.25), .removeFromParent()]))
        return word
    }

    /// Hafifçe hedefi aşıp geri oturur.
    private static func popIn(_ duration: TimeInterval) -> SKAction {
        let over = SKAction.scale(to: 1.12, duration: duration * 0.65)
        over.timingMode = .easeOut
        let settle = SKAction.scale(to: 1, duration: duration * 0.35)
        settle.timingMode = .easeInEaseOut
        return .sequence([over, settle])
    }

    private static func nova(_ text: String, _ font: UIFont) -> SKNode {
        let word = SKSpriteNode(texture: TextArt.texture(text, font: font, style: .init(
            fill: [.white, UIColor(hex: 0xFFE08A), UIColor(hex: 0xFF8A4A)], glow: UIColor(hex: 0xFF7A45)
        )))
        word.setScale(0.01)
        word.run(.sequence([popIn(0.34), .scale(to: 1.09, duration: 1)]))
        return word
    }

    /// Harfler sırayla zıplar.
    private static func jole(_ text: String, _ font: UIFont, _ theme: Theme) -> SKNode {
        let word = SKNode()
        let colors = [0, 1, 3, 4, 5].map { theme.palette[$0] }
        var x = -TextArt.width(text, font: font) / 2
        for (index, character) in text.enumerated() {
            let letter = String(character)
            let width = TextArt.width(letter, font: font)
            defer { x += width }
            guard character != " " else { continue }
            let sprite = SKSpriteNode(texture: TextArt.texture(letter, font: font, style: .init(
                fill: [colors[index % colors.count]], outline: .white, outlineWidth: font.pointSize * 0.3
            )))
            sprite.position = CGPoint(x: x + width / 2, y: 0)
            // Sonraki harfin konturu öncekinin üstüne binmesin.
            sprite.zPosition = -CGFloat(index) * 0.01
            sprite.setScale(0.01)
            let hop = SKAction.moveBy(x: 0, y: font.pointSize * 0.14, duration: 0.22)
            hop.timingMode = .easeInEaseOut
            sprite.run(.sequence([
                .wait(forDuration: Double(index) * 0.034), popIn(0.3), .repeatForever(.sequence([hop, hop.reversed()])),
            ]))
            word.addChild(sprite)
        }
        return word
    }

    /// Altın yazının üstünden ışık kayar.
    private static func kristal(_ text: String, _ font: UIFont) -> SKNode {
        let gold = SKSpriteNode(texture: TextArt.texture(text, font: font, style: .init(
            fill: [UIColor(hex: 0xFFE3A0), UIColor(hex: 0xF0BD55), UIColor(hex: 0xC98A2E)],
            outline: UIColor(hex: 0x2C0514), outlineWidth: font.pointSize * 0.21
        )))
        // Maske, altın yazıyla aynı boyda olmalı ki üst üste otursun.
        let mask = SKSpriteNode(texture: TextArt.texture(text, font: font, style: .init(
            fill: [.white], outline: .clear, outlineWidth: font.pointSize * 0.21
        )))
        let shine = SKSpriteNode(texture: Drawing.texture(size: CGSize(width: 80, height: 8), scale: 1) {
            $0.linear([UIColor.white.withAlphaComponent(0), .white, UIColor.white.withAlphaComponent(0)], from: .zero, to: CGPoint(x: 80, y: 0))
        })
        shine.size = CGSize(width: font.pointSize * 2, height: font.lineHeight * 1.6)
        shine.zRotation = -0.3
        let reach = gold.size.width / 2 + font.pointSize * 1.5
        shine.position.x = -reach
        let crop = SKCropNode()
        crop.maskNode = mask
        crop.zPosition = 1
        crop.addChild(shine)
        gold.addChild(crop)

        gold.alpha = 0
        gold.setScale(1.5)
        let land = SKAction.scale(to: 1, duration: 0.27)
        land.timingMode = .easeOut
        gold.run(.group([land, .fadeIn(withDuration: 0.16)]))
        shine.run(.sequence([.wait(forDuration: 0.2), .moveTo(x: reach, duration: 0.7)]))
        return gold
    }
}
