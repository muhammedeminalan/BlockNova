// Nova: satır beyaza kızışır, ışın geçer, bloklar süpernova gibi patlar; kıvılcımlar skora akar.

import SpriteKit

extension ClearEffects {
    func ignite(_ sprite: SKSpriteNode, _ duration: TimeInterval) -> SKAction {
        let heat = SKSpriteNode(texture: textures.highlight)
        heat.alpha = 0
        sprite.addChild(heat)
        return .group([
            .scale(to: 1.16, duration: duration),
            .run { [weak heat] in heat?.run(.fadeIn(withDuration: duration)) },
        ])
    }

    func supernova(at center: CGPoint, color: UIColor, lineCount: Int) {
        ring(at: center, from: 6, to: 30 + CGFloat(lineCount) * 10, color: color, duration: 0.4)
        for index in 0..<6 {
            let spark = sprite(art.spark, size: .random(in: 5...10) * unit, color: index.isMultiple(of: 2) ? .white : color, at: center, additive: true)
            particles.emit(spark, .init(
                velocity: randomVelocity(80...(220 + CGFloat(lineCount) * 50)), drag: 3, life: .random(in: 0.35...0.7), look: .streak
            ))
        }
        for _ in 0..<2 {
            let ember = sprite(art.spark, size: 11 * unit, color: color, at: center, additive: true)
            particles.emit(ember, .init(
                velocity: CGVector(dx: .random(in: -160...160) * unit, dy: .random(in: -160...60) * unit),
                life: .random(in: 0.65...0.95), target: scorePosition
            ))
        }
    }

    func sendBeams(along lines: CompletedLines) {
        let middle = CGFloat(GameBoard.size - 1) / 2
        let beams = lines.rows.map { (CGPoint(x: 0, y: (middle - CGFloat($0)) * metrics.cell), CGFloat(0)) }
            + lines.cols.map { (CGPoint(x: (CGFloat($0) - middle) * metrics.cell, y: 0), CGFloat.pi / 2) }
        for (position, rotation) in beams {
            let beam = sprite(art.spark, size: metrics.cell, color: UIColor(hex: 0xFFF3D6), at: position, additive: true)
            beam.zRotation = rotation
            beam.alpha = 0.85
            particles.addChild(beam)
            let sweep = SKAction.resize(toWidth: metrics.boardSide * 1.15, duration: 0.16)
            sweep.timingMode = .easeOut
            beam.run(.sequence([
                .group([sweep, .resize(toHeight: 2, duration: 0.42), .fadeOut(withDuration: 0.42)]),
                .removeFromParent(),
            ]))
        }
    }

    func shockwave() {
        ring(at: .zero, from: 20, to: 420, color: UIColor(hex: 0xFFD9A0), duration: 0.8, isWave: true)
        guard !reduceMotion else { return }
        let flash = SKSpriteNode(color: UIColor(hex: 0xFFF1D9), size: metrics.size)
        flash.position = CGPoint(x: metrics.size.width / 2 - metrics.boardCenter.x, y: metrics.size.height / 2 - metrics.boardCenter.y)
        flash.alpha = 0.38
        particles.addChild(flash)
        flash.run(.sequence([.fadeOut(withDuration: 0.4), .removeFromParent()]))
    }
}
