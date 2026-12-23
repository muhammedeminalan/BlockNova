// Kristal: üstünden ışık geçer, taş çatlar, köşeli parçalara ayrılıp dökülür.

import SpriteKit

extension ClearEffects {
    func fracture(_ sprite: SKSpriteNode, _ duration: TimeInterval) -> SKAction {
        let gleam = SKSpriteNode(texture: textures.highlight)
        gleam.color = UIColor(hex: 0xFFF0CD)
        gleam.colorBlendFactor = 1
        gleam.blendMode = .add
        gleam.alpha = 0
        let crack = SKSpriteNode(texture: textures.crack)
        crack.setScale(0.1)
        crack.isHidden = true
        sprite.addChild(gleam)
        sprite.addChild(crack)

        let home = sprite.position, jitter = reduceMotion ? 0 : 1.6 * unit
        let tremble = SKAction.customAction(withDuration: duration) { node, elapsed in
            let reach = jitter * elapsed / CGFloat(duration)
            node.position = CGPoint(x: home.x + .random(in: -1...1) * reach, y: home.y + .random(in: -1...1) * reach)
        }
        return .group([
            tremble,
            .run { [weak gleam] in
                gleam?.run(.sequence([.fadeAlpha(to: 0.7, duration: duration * 0.25), .fadeOut(withDuration: duration * 0.25)]))
            },
            .run { [weak crack] in
                crack?.run(.sequence([.wait(forDuration: duration * 0.3), .unhide(), .scale(to: 1, duration: duration * 0.45)]))
            },
        ])
    }

    func shatter(at center: CGPoint, type: BlockShapeType, lineCount: Int) {
        for shard in textures.shards(for: type) {
            let piece = SKSpriteNode(texture: shard.texture)
            piece.position = CGPoint(x: center.x + shard.offset.x, y: center.y + shard.offset.y)
            let distance = max(1, hypot(shard.offset.x, shard.offset.y))
            let speed = CGFloat.random(in: 60...(150 + CGFloat(lineCount) * 25))
            particles.emit(piece, .init(
                velocity: CGVector(
                    dx: (shard.offset.x / distance * speed + .random(in: -25...25)) * unit,
                    dy: (shard.offset.y / distance * speed + .random(in: 50...150)) * unit
                ),
                gravity: 900 * unit, spin: .random(in: -9...9), life: .random(in: 0.75...1.15)
            ))
        }
        for _ in 0..<2 {
            let spot = CGPoint(x: center.x + .random(in: -18...18) * unit, y: center.y + .random(in: -18...18) * unit)
            particles.emit(sprite(art.glint, size: .random(in: 14...26) * unit, at: spot), .init(
                velocity: CGVector(dx: 0, dy: 14 * unit), life: .random(in: 0.4...0.8), delay: .random(in: 0...0.25), look: .glint
            ))
        }
    }

    func coinFountain() {
        for _ in 0..<34 {
            particles.emit(sprite(art.coin, size: .random(in: 11...18) * unit, at: .zero), .init(
                velocity: CGVector(dx: .random(in: -260...260) * unit, dy: .random(in: 80...430) * unit),
                gravity: 620 * unit, spin: .random(in: 6...13), life: .random(in: 1...1.6), look: .coin
            ))
        }
    }
}
