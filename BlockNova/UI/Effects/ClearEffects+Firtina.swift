// Fırtına: dalga satırı yutar, bloklar suya dönüşür. Kombo olunca şimşek çakar, hamsiler zıplar.

import SpriteKit

extension ClearEffects {
    func rollWave(along lines: CompletedLines) {
        let reach = metrics.boardSide / 2
        for (center, rotation) in lanes(of: lines) {
            let lane = SKNode()
            lane.position = center
            lane.zRotation = rotation
            particles.addChild(lane)
            let crest = SKSpriteNode(texture: art.crest, size: CGSize(width: 150 * unit, height: 72 * unit))
            crest.position = CGPoint(x: -reach - 40 * unit, y: 6 * unit)
            lane.addChild(crest)
            crest.run(.group([
                .moveTo(x: reach, duration: 0.6),
                .sequence([.wait(forDuration: 0.4), .fadeOut(withDuration: 0.2)]),
            ]))
            lane.run(.sequence([.wait(forDuration: 0.62), .removeFromParent()]))
        }
    }

    /// Blok tabanı yerinde kalarak çöker.
    func melt(_ sprite: SKSpriteNode, _ duration: TimeInterval) -> SKAction {
        let sink = SKAction.group([
            .scaleX(to: 1.16, y: 0.12, duration: duration),
            .moveBy(x: 0, y: -metrics.tile * 0.42, duration: duration),
        ])
        sink.timingMode = .easeIn
        return sink
    }

    func splash(at center: CGPoint, type: BlockShapeType, lineCount: Int) {
        let color = theme.color(for: type)
        let colors = [color, theme.secondColor(Theme.colorIndex(for: type)) ?? color, UIColor(hex: 0xEAF6FC)]
        for _ in 0..<8 {
            let spot = CGPoint(x: center.x + .random(in: -14...14) * unit, y: center.y - 8 * unit)
            particles.emit(sprite(art.droplet, size: .random(in: 5...14) * unit, color: colors.randomElement(), at: spot), .init(
                velocity: CGVector(dx: .random(in: -130...130) * unit, dy: .random(in: 80...(330 + CGFloat(lineCount) * 20)) * unit),
                gravity: 880 * unit, life: .random(in: 0.5...0.95), look: .shrink
            ))
        }
        let ripple = sprite(art.ring, size: 72 * unit, color: UIColor(hex: 0xEAF6FC), at: CGPoint(x: center.x, y: center.y - 12 * unit))
        ripple.xScale = 0.2
        ripple.yScale = 0.07
        particles.addChild(ripple)
        ripple.run(.sequence([.group([.scaleX(to: 1, y: 0.34, duration: 0.4), .fadeOut(withDuration: 0.4)]), .removeFromParent()]))
    }

    func strikeLightning(lineCount: Int) {
        flash(UIColor(hex: 0xD8F1FF), alpha: 0.42)
        let half = metrics.size.width / 2, top = screenOrigin.y + metrics.size.height
        for index in 0..<lineCount {
            let bolt = SKSpriteNode(texture: art.bolts[index % art.bolts.count])
            bolt.setScale(unit)
            bolt.anchorPoint = CGPoint(x: 0.5, y: 1)
            bolt.position = CGPoint(x: .random(in: -half...half) * 0.75, y: top + 10)
            bolt.zPosition = -1
            bolt.alpha = 0
            particles.addChild(bolt)
            bolt.run(.sequence([
                .wait(forDuration: Double(index) * 0.09), .fadeIn(withDuration: 0.03), .fadeAlpha(to: 0.4, duration: 0.08),
                .fadeIn(withDuration: 0.05), .fadeOut(withDuration: 0.3), .removeFromParent(),
            ]))
        }
        for index in 0..<(4 + lineCount * 3) {
            let side: CGFloat = index.isMultiple(of: 2) ? 1 : -1
            let fish = SKSpriteNode(texture: art.anchovy)
            let scale = CGFloat.random(in: 0.8...1.15) * unit
            fish.size = CGSize(width: fish.size.width * scale, height: fish.size.height * scale)
            fish.position = CGPoint(x: -side * .random(in: 20...190) * unit, y: screenOrigin.y + .random(in: 40...110) * unit)
            particles.emit(fish, .init(
                velocity: CGVector(dx: side * .random(in: 70...170) * unit, dy: .random(in: 520...760) * unit),
                gravity: 900 * unit, life: 1.6, delay: .random(in: 0...0.5), look: .dart
            ))
        }
    }
}
