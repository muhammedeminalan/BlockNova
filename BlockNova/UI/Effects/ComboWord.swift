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
        case .aslan: aslan(text, font)
        case .kartal: kartal(text, font)
        case .kanarya: kanarya(text, font)
        case .firtina: firtina(text, font)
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
        let colors = [0, 1, 3, 4, 5].map { theme.palette[$0] }
        return letters(text, font) { index in
            .init(fill: [colors[index % colors.count]], outline: .white, outlineWidth: font.pointSize * 0.3)
        } move: { hopIn($0, $1, height: font.pointSize * 0.14) }
    }

    private static func letters(
        _ text: String, _ font: UIFont, style: (Int) -> TextArt.Style, move: (SKSpriteNode, Int) -> Void
    ) -> SKNode {
        let word = SKNode()
        var x = -TextArt.width(text, font: font) / 2
        for (index, character) in text.enumerated() {
            let letter = String(character)
            let width = TextArt.width(letter, font: font)
            defer { x += width }
            guard character != " " else { continue }
            // Katmanlar ayrıdır: hiçbir harfin konturu komşu harfin üstüne binmez.
            let look = style(index)
            let sprite = SKSpriteNode(texture: TextArt.texture(letter, font: font, style: look.rimLayer))
            for (layer, part) in [look.outlineLayer, look.fillLayer].enumerated() {
                let node = SKSpriteNode(texture: TextArt.texture(letter, font: font, style: part))
                node.zPosition = CGFloat(layer + 1) * 0.3
                sprite.addChild(node)
            }
            sprite.position = CGPoint(x: x + width / 2, y: 0)
            move(sprite, index)
            word.addChild(sprite)
        }
        return word
    }

    private static func hopIn(_ sprite: SKSpriteNode, _ index: Int, height: CGFloat) {
        sprite.setScale(0.01)
        let hop = SKAction.moveBy(x: 0, y: height, duration: 0.22)
        hop.timingMode = .easeInEaseOut
        sprite.run(.sequence([
            .wait(forDuration: Double(index) * 0.034), popIn(0.3), .repeatForever(.sequence([hop, hop.reversed()])),
        ]))
    }

    /// Yukarıdan hızla çarpar.
    private static func aslan(_ text: String, _ font: UIFont) -> SKNode {
        let word = SKSpriteNode(texture: TextArt.texture(text, font: font, style: .init(
            fill: [UIColor(hex: 0xFFF6D8), UIColor(hex: 0xFDB913), UIColor(hex: 0xFF7A1C)],
            outline: UIColor(hex: 0x5E0014), outlineWidth: font.pointSize * 0.26
        )))
        word.zRotation = 0.06
        word.setScale(2.1)
        let land = SKAction.scale(to: 1, duration: 0.24)
        land.timingMode = .easeOut
        word.run(.sequence([land, .scale(to: 1.08, duration: 1.1)]))
        return word
    }

    /// Eğik siyah şerit soldan açılır.
    private static func kartal(_ text: String, _ font: UIFont) -> SKNode {
        let p = font.pointSize, width = TextArt.width(text, font: font) + p * 0.9, height = p * 1.3
        let ribbon = SKSpriteNode(texture: Drawing.texture(size: CGSize(width: width + p * 0.6, height: height)) { context in
            // Şerit de harfler de sağa yatıktır.
            context.concatenate(CGAffineTransform(a: 1, b: 0, c: -0.16, d: 1, tx: p * 0.3 + height * 0.08, ty: 0))
            context.fill(UIBezierPath(rect: CGRect(x: 0, y: 0, width: width, height: p * 1.16)), MascotArt.ink)
            context.fill(UIBezierPath(rect: CGRect(x: 0, y: p * 1.16, width: width, height: p * 0.13)), UIColor(hex: 0xD5122C))
        })
        let label = SKSpriteNode(texture: TextArt.texture(text, font: font, style: .init(fill: [.white])))
        label.position.y = p * 0.05
        label.zPosition = 0.1
        ribbon.addChild(label)
        ribbon.position.x = -p * 3.5
        ribbon.xScale = 0.01
        let slide = SKAction.group([.moveTo(x: 0, duration: 0.26), .scaleX(to: 1, duration: 0.26)])
        slide.timingMode = .easeOut
        ribbon.run(slide)
        // Kayan şerit, sahnenin verdiği konumu bozmasın.
        let word = SKNode()
        word.addChild(ribbon)
        return word
    }

    private static func kanarya(_ text: String, _ font: UIFont) -> SKNode {
        letters(text, font) { _ in
            .init(
                fill: [UIColor(hex: 0xFFE100)], outline: MascotArt.navy, outlineWidth: font.pointSize * 0.22,
                rim: .white, rimWidth: font.pointSize * 0.42
            )
        } move: { hopIn($0, $1, height: font.pointSize * 0.18) }
    }

    /// Harfler suyun üstündeymiş gibi dalgalanır.
    private static func firtina(_ text: String, _ font: UIFont) -> SKNode {
        let height = font.pointSize * 0.13
        return letters(text, font) { _ in
            .init(
                fill: [.white, UIColor(hex: 0xA5E3FB), UIColor(hex: 0x3FB4E8)],
                outline: UIColor(hex: 0x5C0C26), outlineWidth: font.pointSize * 0.28
            )
        } move: { sprite, index in
            sprite.setScale(0.01)
            sprite.run(popIn(0.3))
            sprite.run(.customAction(withDuration: duration) { node, elapsed in
                node.position.y = sin(elapsed * 6 - CGFloat(index) * 0.75) * height
            })
        }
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
