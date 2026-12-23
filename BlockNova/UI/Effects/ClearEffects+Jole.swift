// Jöle: bloklar şaşırır, ezilip esner ve damlalara ayrılır; komşular sallanır.

import SpriteKit

extension ClearEffects {
    func squash(_ sprite: SKSpriteNode, _ duration: TimeInterval) -> SKAction {
        let half = metrics.tile / 2
        return .sequence([
            .run { [weak sprite, face = textures.surprisedFace] in
                sprite?.addChild(SKSpriteNode(texture: face))
            },
            // Alt kenar yerinde kalsın diye ölçekle birlikte merkez de kayar.
            .group([
                .scaleX(to: 1.24, y: 0.7, duration: duration * 0.4),
                .moveBy(x: 0, y: -half * 0.3, duration: duration * 0.4),
            ]),
            .group([
                .scaleX(to: 1.3, y: 1.32, duration: duration * 0.6),
                .moveBy(x: 0, y: half * 0.62, duration: duration * 0.6),
            ]),
        ])
    }

    func pop(at point: GridPoint, center: CGPoint, color: UIColor, lineCount: Int) {
        ring(at: center, from: 14, to: 36, color: .white, duration: 0.28)
        for index in 0..<8 {
            let tone = index.isMultiple(of: 3) ? color.mixed(with: .white, 0.5) : color
            let drop = sprite(art.droplet, size: .random(in: 6...17) * unit, color: tone, at: center)
            var velocity = randomVelocity(70...(210 + CGFloat(lineCount) * 30))
            velocity.dy += 110 * unit
            particles.emit(drop, .init(velocity: velocity, gravity: 720 * unit, life: .random(in: 0.5...0.9), look: .shrink))
        }
        board.wobble(around: point)
    }

    func confettiRain(_ colors: [UIColor]? = nil) {
        let top = metrics.size.height - metrics.boardCenter.y
        for _ in 0..<70 {
            let strip = sprite(
                art.confetti, size: 1, color: (colors ?? theme.palette).randomElement(),
                at: CGPoint(x: .random(in: -0.5...0.5) * metrics.size.width, y: top + .random(in: 10...160))
            )
            let length = CGFloat.random(in: 10...18) * unit
            strip.size = CGSize(width: length, height: length / 2)
            strip.zRotation = .random(in: 0...(2 * .pi))
            particles.emit(strip, .init(
                velocity: CGVector(dx: .random(in: -30...30) * unit, dy: -.random(in: 120...260) * unit),
                gravity: 160 * unit, spin: .random(in: -8...8), life: .random(in: 1.2...2)
            ))
        }
    }
}
