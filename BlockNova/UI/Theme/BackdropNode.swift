// Temanın hareketli arka planı. Oyun sahnesi de menüler de aynı düğümü kullanır.

import SpriteKit

final class BackdropNode: SKNode {
    private let theme: Theme
    private let size: CGSize
    private var time: CGFloat = 0
    private var pulse: CGFloat = 0
    private var warp: CGFloat = 0

    private struct Drifter {
        let node: SKSpriteNode
        let depth: CGFloat
        let phase: CGFloat
    }
    private var drifters: [Drifter] = []
    private let glow = SKSpriteNode()
    private var scenery: FanScenery?

    /// `focus`: ışığın toplandığı yer (oyunda skor ya da tahta).
    init(theme: Theme, size: CGSize, focus: CGPoint) {
        self.theme = theme
        self.size = size
        super.init()

        let base = SKSpriteNode(texture: Drawing.texture(size: size, scale: 2) { [theme] context in
            Self.drawBase(theme, size, context)
        })
        base.size = size
        base.position = CGPoint(x: size.width / 2, y: size.height / 2)
        base.blendMode = .replace
        addChild(base)

        glow.position = focus
        glow.zPosition = 1
        switch theme.id {
        case .nova: buildNova()
        case .jole: buildJole()
        case .kristal: buildKristal()
        case .aslan, .kartal, .kanarya, .firtina:
            let scenery = FanScenery(theme: theme, size: size)
            addChild(scenery)
            self.scenery = scenery
        }
    }

    @available(*, unavailable)
    required init?(coder aDecoder: NSCoder) { fatalError("init(coder:) desteklenmez") }

    /// Çizgi kırılınca arka plan da tepki verir.
    func react(lineCount: Int) {
        pulse = min(1, 0.35 * CGFloat(lineCount))
        if !UIAccessibility.isReduceMotionEnabled { warp = 0.35 + 0.25 * CGFloat(lineCount) }
    }

    func advance(by dt: CGFloat) {
        time += dt
        pulse *= exp(-dt * 1.6)
        warp *= exp(-dt * 2.5)

        switch theme.id {
        case .nova:
            for star in drifters {
                let twinkle = pow(sin(time * 2 + star.phase), 2)
                star.node.alpha = (0.35 + 0.45 * twinkle) * star.depth
                star.node.yScale = 1 + warp * 14 * star.depth
                star.node.position.y -= (7 + warp * 260) * star.depth * dt
                if star.node.position.y < -20 { star.node.position.y += size.height + 40 }
            }
            glow.setScale(1 + 0.05 * sin(time * 2) + pulse * 0.5)
        case .jole:
            for cloud in drifters {
                cloud.node.position.x += cloud.depth * dt
                let half = cloud.node.size.width / 2
                if cloud.node.position.x > size.width + half { cloud.node.position.x = -half }
            }
        case .kristal:
            glow.alpha = pulse * 0.35
            glow.zRotation = -time * 0.4
        case .aslan, .kartal, .kanarya, .firtina:
            scenery?.advance(time: time, dt: dt, pulse: pulse)
        }
    }

    // MARK: - Hareketli parçalar

    private func buildNova() {
        let dot = Drawing.texture(size: CGSize(width: 4, height: 4)) {
            $0.fill(UIBezierPath(ovalIn: CGRect(x: 0.5, y: 0.5, width: 3, height: 3)), .white)
        }
        for _ in 0..<110 {
            let depth = CGFloat.random(in: 0.3...1)
            let star = SKSpriteNode(texture: dot, size: CGSize(width: 2.4 * depth, height: 2.4 * depth))
            star.position = CGPoint(x: .random(in: 0...size.width), y: .random(in: 0...size.height))
            star.zPosition = 1
            addChild(star)
            drifters.append(Drifter(node: star, depth: depth, phase: .random(in: 0...(2 * .pi))))
        }
        let radius = size.width * 0.42
        glow.texture = Drawing.texture(size: CGSize(width: radius * 2, height: radius * 2), scale: 1) {
            $0.radial(
                [UIColor(hex: 0xFFD9A0).withAlphaComponent(0.4), UIColor(hex: 0xFF7A45).withAlphaComponent(0.2), UIColor(hex: 0xFF5A5F).withAlphaComponent(0)],
                center: CGPoint(x: radius, y: radius), radius: radius
            )
        }
        glow.size = CGSize(width: radius * 2, height: radius * 2)
        addChild(glow)
    }

    private func buildJole() {
        let cloud = Drawing.texture(size: CGSize(width: 96, height: 56)) { context in
            // Tek yol: üst üste binen daireler yarı saydamlıkta iz bırakmasın.
            let path = UIBezierPath()
            for (x, y, r) in [(24.0, 32.0, 22.0), (48.0, 27.0, 26.0), (73.0, 33.0, 21.0)] {
                path.append(UIBezierPath(ovalIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)))
            }
            context.fill(path, .white)
        }
        for index in 0..<4 {
            let scale: CGFloat = index.isMultiple(of: 2) ? 0.8 : 1.2
            let node = SKSpriteNode(texture: cloud, size: CGSize(width: 96 * scale, height: 56 * scale))
            node.alpha = 0.72
            node.position = CGPoint(
                x: (CGFloat(index) * 137).truncatingRemainder(dividingBy: size.width),
                y: size.height * (0.92 - CGFloat(index) * 0.062)
            )
            node.zPosition = 1
            addChild(node)
            drifters.append(Drifter(node: node, depth: 6 + CGFloat(index) * 2, phase: 0))
        }
    }

    private func buildKristal() {
        let radius = max(size.width, size.height) * 0.6
        glow.texture = Drawing.texture(size: CGSize(width: radius * 2, height: radius * 2), scale: 1) {
            Self.drawRays($0, center: CGPoint(x: radius, y: radius), radius: radius, count: 12, color: UIColor(hex: 0xFFE2A0))
        }
        glow.size = CGSize(width: radius * 2, height: radius * 2)
        glow.alpha = 0
        addChild(glow)
    }

    static func drawRays(_ context: CGContext, center: CGPoint, radius: CGFloat, count: Int, color: UIColor) {
        for index in 0..<count {
            let angle = CGFloat(index) * 2 * .pi / CGFloat(count)
            let corners = [-0.066, 0.066].map { spread in
                CGPoint(x: center.x + cos(angle + spread) * radius, y: center.y + sin(angle + spread) * radius)
            }
            context.fill(Drawing.polygon([center] + corners), color)
        }
    }

    // MARK: - Sabit zemin

    private static func drawBase(_ theme: Theme, _ size: CGSize, _ context: CGContext) {
        let w = size.width, h = size.height
        context.linear(theme.background, from: .zero, to: CGPoint(x: 0, y: h))
        func blob(_ hex: UInt32, _ alpha: CGFloat, x: CGFloat, y: CGFloat, radius: CGFloat) {
            let color = UIColor(hex: hex)
            context.radial([color.withAlphaComponent(alpha), color.withAlphaComponent(0)], center: CGPoint(x: x, y: y), radius: radius)
        }
        switch theme.id {
        case .nova:
            blob(0xB0306A, 0.33, x: w * 0.15, y: h * 0.76, radius: w * 0.82)
            blob(0x2F6BD6, 0.27, x: w * 0.92, y: h * 0.36, radius: w * 0.72)
        case .jole:
            func hill(_ hex: UInt32, x: CGFloat, y: CGFloat, width: CGFloat) {
                let rect = CGRect(x: x - width / 2, y: y, width: width, height: w * 0.77)
                context.fill(UIBezierPath(ovalIn: rect), UIColor(hex: hex))
            }
            hill(0xFFB3D1, x: w * 0.18, y: h * 0.846, width: w * 1.33)
            hill(0xFFD08A, x: w * 0.87, y: h * 0.865, width: w * 1.28)
        case .kristal:
            blob(0xC4405A, 0.47, x: w / 2, y: h * 0.13, radius: w * 0.85)
            let step: CGFloat = 26
            let diamonds = UIBezierPath()
            for (row, y) in stride(from: -step, through: h + step, by: step).enumerated() {
                for x in stride(from: row.isMultiple(of: 2) ? 0 : step, through: w + step, by: step * 2) {
                    diamonds.move(to: CGPoint(x: x, y: y - step))
                    diamonds.addLine(to: CGPoint(x: x + step, y: y))
                    diamonds.move(to: CGPoint(x: x, y: y - step))
                    diamonds.addLine(to: CGPoint(x: x - step, y: y))
                }
            }
            context.stroke(diamonds, UIColor(hex: 0xFFD9A0).withAlphaComponent(0.07), width: 1)
        case .aslan, .kartal, .kanarya, .firtina:
            FanScenery.drawBase(theme, size, context)
        }
    }
}
