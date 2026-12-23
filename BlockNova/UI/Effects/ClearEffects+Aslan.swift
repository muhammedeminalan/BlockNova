// Aslan: pençe satırı boydan boya yırtar, bloklar ikiye ayrılır. Kombo olunca tribünde meşale yanar.

import SpriteKit

extension ClearEffects {
    func slash(along lines: CompletedLines) {
        let length = metrics.boardSide + 24 * unit
        for (center, rotation) in lanes(of: lines) {
            let paw = SKNode()
            paw.position = center
            paw.zRotation = rotation
            particles.addChild(paw)
            for offset in [-12.0, 0, 12] {
                let claw = SKSpriteNode(texture: art.claw, size: CGSize(width: length, height: 34 * unit))
                claw.anchorPoint = CGPoint(x: 0, y: 0.5)
                claw.position = CGPoint(x: -length / 2, y: offset * unit)
                claw.blendMode = .add
                claw.xScale = 0.01
                let strike = SKAction.scaleX(to: 1, duration: 0.2)
                strike.timingMode = .easeOut
                paw.addChild(claw)
                claw.run(strike)
            }
            paw.run(.sequence([.wait(forDuration: 0.2), .fadeOut(withDuration: 0.3), .removeFromParent()]))
        }
    }

    func tear(_ sprite: SKSpriteNode, _ type: BlockShapeType, _ duration: TimeInterval) -> SKAction {
        let marks = SKSpriteNode(texture: textures.clawMarks)
        marks.alpha = 0
        marks.zPosition = 0.2
        sprite.addChild(marks)
        let halves = textures.halves(for: type)
        return .sequence([
            .run { [weak marks] in marks?.run(.fadeIn(withDuration: duration * 0.3)) },
            .wait(forDuration: duration * 0.45),
            .run { [weak sprite, unit] in
                guard let sprite else { return }
                // Blok yerini iki yarısına bırakır.
                sprite.texture = nil
                sprite.color = .clear
                for (texture, side) in zip(halves, [-1.0, 1.0]) {
                    let half = SKSpriteNode(texture: texture)
                    sprite.addChild(half)
                    half.run(.group([
                        .moveBy(x: side * 9 * unit, y: -4 * unit, duration: duration * 0.55),
                        .rotate(byAngle: -side * 0.22, duration: duration * 0.55),
                    ]))
                }
            },
            .wait(forDuration: duration * 0.55),
        ])
    }

    func throwHalves(at center: CGPoint, type: BlockShapeType, lineCount: Int) {
        for (texture, side) in zip(textures.halves(for: type), [-1.0, 1.0]) {
            let half = SKSpriteNode(texture: texture)
            half.position = CGPoint(x: center.x + side * 9 * unit, y: center.y - 4 * unit)
            half.zRotation = -side * 0.22
            particles.emit(half, .init(
                velocity: CGVector(dx: side * .random(in: 60...150) * unit, dy: .random(in: 70...190) * unit),
                gravity: 820 * unit, spin: -side * .random(in: 3...9), life: .random(in: 0.6...0.9)
            ))
        }
        for _ in 0..<5 {
            let color = [0xFFD862, 0xFF8A1C, 0xFFF3D6].randomElement().map { UIColor(hex: $0) }
            var velocity = randomVelocity(90...(240 + CGFloat(lineCount) * 40))
            velocity.dy += 40 * unit
            particles.emit(sprite(art.spark, size: .random(in: 5...10) * unit, color: color, at: center, additive: true), .init(
                velocity: velocity, gravity: 260 * unit, drag: 2, life: .random(in: 0.4...0.8), look: .streak
            ))
        }
    }

    func lightFlares(lineCount: Int) {
        flash(UIColor(hex: 0xFF7A1C), alpha: 0.3)
        for side in [-1.0, 1.0] as [CGFloat] {
            let corner = CGPoint(x: side * (metrics.size.width / 2 - 26 * unit), y: screenOrigin.y + 34 * unit)
            for _ in 0..<(10 + lineCount * 7) {
                let color = [0xFDB913, 0xE4002B, 0xFF8A1C].randomElement().map { UIColor(hex: $0) }
                particles.emit(sprite(art.spark, size: .random(in: 32...68) * unit, color: color, at: corner), .init(
                    velocity: CGVector(dx: -side * .random(in: 0...120) * unit, dy: .random(in: 160...460) * unit),
                    drag: 1.1, life: .random(in: 0.9...1.7), delay: .random(in: 0...0.5), look: .smoke
                ))
            }
        }
    }
}
