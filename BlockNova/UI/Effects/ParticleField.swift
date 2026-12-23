// Kıvılcım, damla, cam kırığı, konfeti ve para: hepsi aynı basit fizikle uçar.

import SpriteKit

final class ParticleField: SKNode {
    enum Look {
        /// Ömrünün sonuna doğru solar.
        case fade
        /// Solarken küçülür.
        case shrink
        /// Hız yönünde uzar.
        case streak
        /// Parlayıp söner.
        case glint
        /// Kendi ekseninde döner.
        case coin
        /// Büyüyerek dağılan duman.
        case smoke
        /// Uçtuğu yöne bakar; dokusu sağa dönüktür.
        case dart
    }

    struct Motion {
        var velocity = CGVector.zero
        /// Aşağı doğru ivme.
        var gravity: CGFloat = 0
        var drag: CGFloat = 0
        var spin: CGFloat = 0
        var life: CGFloat
        var delay: CGFloat = 0
        var target: CGPoint?
        var look = Look.fade
    }

    private struct Particle {
        let node: SKSpriteNode
        let size: CGSize
        var motion: Motion
        var age: CGFloat = 0
        var turn: CGFloat = 0
    }

    private static let limit = 700
    private var particles: [Particle] = []

    func emit(_ node: SKSpriteNode, _ motion: Motion) {
        guard particles.count < Self.limit else { return }
        node.isHidden = motion.delay > 0
        addChild(node)
        particles.append(Particle(node: node, size: node.size, motion: motion))
    }

    func advance(by dt: CGFloat) {
        guard !particles.isEmpty else { return }
        for index in particles.indices { step(&particles[index], dt) }
        particles.removeAll { particle in
            guard particle.age >= particle.motion.life else { return false }
            particle.node.removeFromParent()
            return true
        }
    }

    private func step(_ particle: inout Particle, _ dt: CGFloat) {
        if particle.motion.delay > 0 {
            particle.motion.delay -= dt
            return
        }
        let node = particle.node
        node.isHidden = false
        particle.age += dt
        let progress = min(1, particle.age / particle.motion.life)

        var velocity = particle.motion.velocity
        if let target = particle.motion.target {
            // Önce savrulur, sonra hedefe giderek daha güçlü çekilir.
            let pull = progress * progress * 0.5
            velocity.dx += ((target.x - node.position.x) * 9 - velocity.dx) * pull
            velocity.dy += ((target.y - node.position.y) * 9 - velocity.dy) * pull
        }
        let damping = exp(-dt * particle.motion.drag)
        velocity.dx *= damping
        velocity.dy = velocity.dy * damping - particle.motion.gravity * dt
        particle.motion.velocity = velocity
        node.position.x += velocity.dx * dt
        node.position.y += velocity.dy * dt

        node.alpha = min(1, (1 - progress) * 1.6)
        switch particle.motion.look {
        case .fade:
            node.zRotation += particle.motion.spin * dt
        case .shrink:
            node.setScale(1 - progress * 0.6)
        case .streak:
            let speed = hypot(velocity.dx, velocity.dy)
            node.size = CGSize(width: particle.size.width + speed * 0.05, height: particle.size.height * (1 - progress))
            node.zRotation = atan2(velocity.dy, velocity.dx)
        case .glint:
            node.alpha = 1
            node.setScale(max(0.01, sin(progress * .pi)))
        case .coin:
            particle.turn += particle.motion.spin * dt
            node.xScale = abs(cos(particle.turn)) * 0.9 + 0.1
        case .smoke:
            node.alpha = 0.4 * (1 - progress)
            node.setScale(0.5 + progress * 1.5)
        case .dart:
            node.zRotation = atan2(velocity.dy, velocity.dx)
            node.yScale = velocity.dx < 0 ? -1 : 1
        }
    }
}
