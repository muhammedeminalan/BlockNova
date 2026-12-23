// Kanarya: bloklar zıplar ve küçük kuşlara dönüşüp uçar. Kombo olunca serpantin yağar.

import SpriteKit

extension ClearEffects {
    func flashBand(along lines: CompletedLines) {
        for (center, rotation) in lanes(of: lines) {
            let band = sprite(art.confetti, size: 1, color: UIColor(hex: 0xFFFBD0), at: center)
            band.size = CGSize(width: metrics.cell, height: metrics.cell)
            band.zRotation = rotation
            particles.addChild(band)
            let open = SKAction.resize(toWidth: metrics.boardSide, duration: 0.2)
            open.timingMode = .easeOut
            band.run(.sequence([.group([open, .resize(toHeight: 0, duration: 0.4)]), .removeFromParent()]))
        }
    }

    func hop(_ sprite: SKSpriteNode, _ duration: TimeInterval) -> SKAction {
        for side in [-1.0, 1.0] as [CGFloat] {
            let wing = SKSpriteNode(texture: art.wing, size: CGSize(width: 14 * unit, height: 30 * unit))
            wing.position = CGPoint(x: side * metrics.tile * 0.5, y: 4 * unit)
            wing.zPosition = -0.1
            wing.setScale(0.01)
            sprite.addChild(wing)
            // Sıra blokta bekler; kanat zıplamayla birlikte açılsın diye eylemi o çalıştırır.
            wing.name = side < 0 ? "left" : "right"
        }
        let crouch = SKAction.scaleX(to: 1.21, y: 0.79, duration: duration * 0.3)
        let leap = SKAction.group([
            .scaleX(to: 0.85, y: 0.95, duration: duration * 0.7),
            .moveBy(x: 0, y: 16 * unit, duration: duration * 0.7),
        ])
        leap.timingMode = .easeOut
        let flap = SKAction.run { [weak sprite] in
            for wing in sprite?.children ?? [] {
                let side: CGFloat = wing.name == "left" ? 1 : -1
                wing.run(.scale(to: 1, duration: duration * 0.5))
                wing.run(.repeatForever(.sequence([
                    .rotate(toAngle: side * 1.2, duration: 0.05), .rotate(toAngle: -side * 0.2, duration: 0.05),
                ])))
            }
        }
        return .sequence([crouch, flap, leap])
    }

    func releaseBird(at center: CGPoint, type: BlockShapeType) {
        let isWhite = !Theme.colorIndex(for: type).isMultiple(of: 2)
        let bird = art.birds[isWhite ? 1 : 0].makeBird(size: .random(in: 8...12) * unit)
        let speed = CGFloat.random(in: -120...120)
        bird.position = CGPoint(x: center.x, y: center.y + 16 * unit)
        bird.xScale = speed < 0 ? -1 : 1
        bird.zRotation = speed < 0 ? -0.35 : 0.35
        particles.emit(bird, .init(
            velocity: CGVector(dx: speed * unit, dy: .random(in: 60...150) * unit), gravity: -330 * unit, life: .random(in: 0.95...1.5)
        ))
        for _ in 0..<4 {
            let color = [0xFFE100, 0xFFFFFF, 0x6FB6FF].randomElement().map { UIColor(hex: $0) }
            var velocity = randomVelocity(60...170)
            velocity.dy += 60 * unit
            particles.emit(sprite(art.droplet, size: .random(in: 6...12) * unit, color: color, at: center), .init(
                velocity: velocity, gravity: 420 * unit, life: .random(in: 0.4...0.7), look: .shrink
            ))
        }
    }

    func throwStreamers(lineCount: Int) {
        let colors = [0x12389C, 0xFFFFFF, 0x2F6BFF, 0xFFE100].map { UIColor(hex: $0) }
        let half = metrics.size.width / 2, top = screenOrigin.y + metrics.size.height
        for _ in 0..<(9 + lineCount * 3) {
            let ribbon = sprite(art.streamer, size: 1, color: colors.randomElement(), at: CGPoint(
                x: .random(in: -half...half), y: top + .random(in: 60...260) * unit
            ))
            ribbon.size = CGSize(width: 40 * unit, height: .random(in: 100...150) * unit)
            particles.emit(ribbon, .init(
                velocity: CGVector(dx: .random(in: -20...20) * unit, dy: -.random(in: 300...470) * unit),
                spin: .random(in: -0.3...0.3), life: .random(in: 1.5...2.2)
            ))
        }
        confettiRain(Array(colors.dropLast()))
    }
}
