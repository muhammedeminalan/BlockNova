// Ana ekranın ortasındaki canlandırma: Nova'da yıldız ve yörüngesi, Jöle'de zıplayan bloklar,
// Kristal'de taşlar, diğerlerinde maskot.

import SpriteKit

final class HeroNode: SKNode {
    /// Çizimin tasarlandığı alan; ekrana göre ölçeklenir.
    static let designSize = CGSize(width: 370, height: 320)

    private let theme: Theme
    private var time: CGFloat = 0
    private var blocks: [SKSpriteNode] = []
    private var accents: [SKSpriteNode] = []
    private var mascot: MascotNode?

    init(theme: Theme) {
        self.theme = theme
        super.init()
        switch theme.id {
        case .nova: buildNova()
        case .jole: buildJole()
        case .kristal: buildKristal()
        case .aslan, .kartal, .kanarya, .firtina: buildMascot()
        }
        advance(by: 0)
    }

    @available(*, unavailable)
    required init?(coder aDecoder: NSCoder) { fatalError("init(coder:) desteklenmez") }

    func advance(by dt: CGFloat) {
        time += dt
        switch theme.id {
        case .nova: moveNova()
        case .jole: moveJole()
        case .kristal: moveKristal()
        case .aslan, .kartal, .kanarya, .firtina: moveMascot()
        }
    }

    @discardableResult
    private func addBlock(_ color: Int, side: CGFloat, z: CGFloat = 0) -> SKSpriteNode {
        let block = SKSpriteNode(texture: SKTexture(image: TileArt.image(theme, color: color, side: side)))
        block.zPosition = z
        addChild(block)
        blocks.append(block)
        return block
    }

    // MARK: - Maskot

    private static let companions: [(x: CGFloat, y: CGFloat, color: Int)] = [(-138, 92, 0), (140, 84, 3), (-146, -66, 1), (146, -74, 5)]

    private func buildMascot() {
        for item in Self.companions { addBlock(item.color, side: 44) }
        let mascot = MascotNode(theme: theme)
        mascot.zPosition = 1
        addChild(mascot)
        self.mascot = mascot
    }

    private func moveMascot() {
        for (index, item) in Self.companions.enumerated() {
            blocks[index].position = CGPoint(x: item.x, y: item.y - sin(time * 1.7 + CGFloat(index) * 1.6) * 8)
            blocks[index].zRotation = -sin(time + CGFloat(index)) * 0.22
        }
        mascot?.advance(to: time)
    }

    // MARK: - Nova

    private func buildNova() {
        let glow = SKSpriteNode(texture: Drawing.texture(size: CGSize(width: 340, height: 340), scale: 1) {
            $0.radial(
                [UIColor(hex: 0xFFF3D6), UIColor(hex: 0xFF8A4A).withAlphaComponent(0.5), UIColor(hex: 0xFF4F86).withAlphaComponent(0)],
                center: CGPoint(x: 170, y: 170), radius: 170
            )
        })
        let star = SKSpriteNode(texture: Drawing.texture(size: CGSize(width: 140, height: 140)) {
            $0.fill(Drawing.star(center: CGPoint(x: 70, y: 70), radius: 69), UIColor(hex: 0xFFFAF0))
        })
        star.zPosition = 1
        accents = [glow, star]
        accents.forEach(addChild)
        for index in 0..<9 { addBlock(index % 7, side: 40 + CGFloat(index % 3) * 8, z: 2) }
    }

    private func moveNova() {
        accents[0].setScale(1 + 0.05 * sin(time * 2))
        accents[1].setScale(0.94 + 0.07 * sin(time * 3))
        for (index, block) in blocks.enumerated() {
            let angle = time * 0.35 + CGFloat(index) * 2 * .pi / 9
            let radius = 126 + CGFloat(index % 3) * 12
            block.position = CGPoint(x: cos(angle) * radius, y: sin(angle) * radius * 0.85)
            block.zRotation = angle
        }
    }

    // MARK: - Jöle

    private static let stack: [(col: CGFloat, row: CGFloat, color: Int)] =
        [(0, 0, 0), (1, 0, 4), (2, 0, 2), (0.5, 1, 6), (1.5, 1, 3), (1, 2, 1)]

    private func buildJole() {
        let dark = UIColor(hex: 0x2A1A4D)
        let smile = Drawing.texture(size: CGSize(width: 40, height: 40)) { context in
            let mouth = UIBezierPath(arcCenter: CGPoint(x: 20, y: 24), radius: 8, startAngle: 0.2, endAngle: .pi - 0.2, clockwise: true)
            context.stroke(mouth, dark, width: 3)
        }
        let eye = Drawing.texture(size: CGSize(width: 10, height: 13)) {
            $0.fill(UIBezierPath(ovalIn: CGRect(x: 0, y: 0, width: 10, height: 13)), dark)
        }
        for item in Self.stack {
            let block = addBlock(item.color, side: 78)
            let mouth = SKSpriteNode(texture: smile)
            mouth.zPosition = 1
            mouth.position.y = -4
            block.addChild(mouth)
            for side in [-13.0, 13.0] {
                let node = SKSpriteNode(texture: eye)
                node.position = CGPoint(x: side, y: 2)
                node.zPosition = 1
                block.addChild(node)
                accents.append(node)
            }
        }
    }

    private func moveJole() {
        for (index, block) in blocks.enumerated() {
            let item = Self.stack[index]
            let bounce = abs(sin(time * 2.6 + CGFloat(index) * 0.5))
            block.position = CGPoint(x: (item.col - 1) * 82, y: -90 + item.row * 76 + bounce * 12)
            block.xScale = 1 + 0.06 * (1 - bounce)
            block.yScale = 1 - 0.07 * (1 - bounce)
            let blinks = sin(time * 1.3 + CGFloat(index) * 2) > 0.97
            accents[index * 2].yScale = blinks ? 0.15 : 1
            accents[index * 2 + 1].yScale = blinks ? 0.15 : 1
        }
    }

    // MARK: - Kristal

    private static let gems: [(x: CGFloat, y: CGFloat, side: CGFloat, color: Int)] =
        [(0, 0, 120, 0), (-98, -34, 74, 4), (98, -34, 74, 3), (-62, 84, 62, 2), (64, 84, 62, 5), (0, -108, 66, 6)]

    private func buildKristal() {
        let rays = SKSpriteNode(texture: Drawing.texture(size: CGSize(width: 660, height: 660), scale: 1) {
            BackdropNode.drawRays($0, center: CGPoint(x: 330, y: 330), radius: 330, count: 14, color: UIColor(hex: 0xFFDF9D))
        })
        rays.alpha = 0.11
        rays.zPosition = -1
        addChild(rays)
        accents = [rays]
        let glint = Drawing.texture(size: CGSize(width: 64, height: 64)) {
            $0.fill(Drawing.star(center: CGPoint(x: 32, y: 32), radius: 31), .white)
        }
        for (index, gem) in Self.gems.enumerated() {
            addBlock(gem.color, side: gem.side, z: CGFloat(index))
            let node = SKSpriteNode(texture: glint, size: CGSize(width: gem.side * 0.48, height: gem.side * 0.48))
            node.zPosition = 10
            addChild(node)
            accents.append(node)
        }
    }

    private func moveKristal() {
        accents[0].zRotation = -time * 0.12
        for (index, gem) in Self.gems.enumerated() {
            let y = gem.y + sin(time * 1.4 + CGFloat(index)) * 5
            blocks[index].position = CGPoint(x: gem.x, y: y)
            blocks[index].zRotation = index == 0 ? 0 : (index.isMultiple(of: 2) ? 0.27 : -0.27)
            let glint = accents[index + 1]
            let phase = (time * 0.6 + CGFloat(index) * 0.37).truncatingRemainder(dividingBy: 1)
            glint.position = CGPoint(x: gem.x - gem.side * 0.22, y: y + gem.side * 0.22)
            glint.setScale(phase < 0.25 ? max(0.01, sin(phase * 4 * .pi)) : 0.01)
        }
    }
}
