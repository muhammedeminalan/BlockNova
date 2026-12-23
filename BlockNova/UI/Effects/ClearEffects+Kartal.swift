// Kartal: rüzgâr satırı süpürür, bloklar tüye dönüşür. Kombo olunca kartal ekranın üstünden geçer.

import SpriteKit

extension ClearEffects {
    func blowWind(along lines: CompletedLines) {
        let reach = metrics.boardSide / 2
        for (center, rotation) in lanes(of: lines) {
            let lane = SKNode()
            lane.position = center
            lane.zRotation = rotation
            particles.addChild(lane)
            for index in 0..<6 {
                let gust = SKSpriteNode(texture: art.wind, size: CGSize(width: .random(in: 70...150) * unit, height: 16 * unit))
                gust.position = CGPoint(x: -reach - 40 * unit, y: .random(in: -18...18) * unit)
                gust.alpha = 0
                lane.addChild(gust)
                let blow = SKAction.moveTo(x: reach + 40 * unit, duration: 0.42)
                blow.timingMode = .easeOut
                gust.run(.sequence([
                    .wait(forDuration: Double(index) * 0.03), .fadeIn(withDuration: 0),
                    .group([blow, .fadeOut(withDuration: 0.42)]),
                ]))
            }
            lane.run(.sequence([.wait(forDuration: 0.65), .removeFromParent()]))
        }
    }

    func blowAway(_ sprite: SKSpriteNode, _ duration: TimeInterval) -> SKAction {
        let lift = SKAction.group([
            .scaleX(to: 0.65, y: 0.25, duration: duration),
            .moveBy(x: 26 * unit, y: 10 * unit, duration: duration),
            .rotate(byAngle: -0.5, duration: duration),
            .fadeAlpha(to: 0.6, duration: duration),
        ])
        lift.timingMode = .easeIn
        return lift
    }

    func scatterFeathers(at center: CGPoint, color: UIColor, lineCount: Int) {
        for index in 0..<3 {
            let spot = CGPoint(x: center.x + .random(in: -12...12) * unit, y: center.y + .random(in: -12...12) * unit)
            particles.emit(feather(index == 0 ? [theme.palette[0], theme.palette[1]].randomElement() ?? color : color, 9...16, at: spot), .init(
                velocity: CGVector(dx: .random(in: -30...(170 + CGFloat(lineCount) * 30)) * unit, dy: .random(in: 30...170) * unit),
                gravity: 150 * unit, drag: 1.9, spin: .random(in: -3...3), life: .random(in: 1...1.8)
            ))
        }
    }

    private func feather(_ color: UIColor, _ length: ClosedRange<CGFloat>, at spot: CGPoint) -> SKSpriteNode {
        let node = SKSpriteNode(texture: art.feather(color))
        let scale = CGFloat.random(in: length) * unit / 28
        node.size = CGSize(width: node.size.width * scale, height: node.size.height * scale)
        node.position = spot
        node.zRotation = .random(in: 0...(2 * .pi))
        return node
    }

    func flyEagle(lineCount: Int) {
        let half = metrics.size.width / 2
        let eagle = SKSpriteNode(texture: art.eagleBody)
        for (texture, side) in zip(art.eagleWings, [-1.0, 1.0]) {
            let wing = SKSpriteNode(texture: texture)
            wing.zPosition = -0.1
            eagle.addChild(wing)
            let down = SKAction.group([.rotate(toAngle: -side * 0.18, duration: 0.28), .scaleY(to: 0.84, duration: 0.28)])
            let up = SKAction.group([.rotate(toAngle: side * 0.18, duration: 0.28), .scaleY(to: 1, duration: 0.28)])
            [down, up].forEach { $0.timingMode = .easeInEaseOut }
            wing.run(.repeatForever(.sequence([down, up])))
        }
        // Baş yukarı çizili; uçtuğu yöne döner.
        let start = CGPoint(x: -half - 150 * unit, y: -170 * unit), end = CGPoint(x: half + 170 * unit, y: 210 * unit)
        eagle.position = start
        eagle.zPosition = 1
        eagle.zRotation = atan2(end.y - start.y, end.x - start.x) - .pi / 2
        eagle.setScale(unit)
        particles.addChild(eagle)
        eagle.run(.sequence([.move(to: end, duration: 1.15), .removeFromParent()]))

        for _ in 0..<(10 + lineCount * 6) {
            let color = [theme.palette[0], theme.palette[1], theme.accent].randomElement() ?? theme.accent
            let spot = CGPoint(x: .random(in: -half...half), y: screenOrigin.y + metrics.size.height + .random(in: -200...120) * unit)
            particles.emit(feather(color, 9...18, at: spot), .init(
                velocity: CGVector(dx: .random(in: -20...60) * unit, dy: -.random(in: 40...140) * unit),
                spin: .random(in: -2...2), life: .random(in: 1.2...2), delay: .random(in: 0.2...0.8)
            ))
        }
    }
}
