// Aslan, Kartal, Kanarya ve Fırtına'nın arka planı: tribün, dağlar, güneş ve deniz.
//
// Ölçüler 390 pt genişliğe göre yazıldı ve ekran genişliğiyle orantılı büyür.
// Alttaki parçalar ekranın altına, üsttekiler üstüne bağlıdır; boy uzayınca araları açılır.

import SpriteKit

final class FanScenery: SKNode {
    private typealias Mover = (_ time: CGFloat, _ dt: CGFloat, _ pulse: CGFloat) -> Void
    private var movers: [Mover] = []
    private let size: CGSize
    private let unit: CGFloat

    init(theme: Theme, size: CGSize) {
        self.size = size
        unit = size.width / 390
        super.init()
        zPosition = 1
        switch theme.id {
        case .nova, .jole, .kristal: break
        case .aslan: buildStadium()
        case .kartal: buildFeathers()
        case .kanarya: buildSun()
        case .firtina: buildStorm()
        }
    }

    @available(*, unavailable)
    required init?(coder aDecoder: NSCoder) { fatalError("init(coder:) desteklenmez") }

    /// `pulse`: çizgi kırılınca 1'e yaklaşır, sonra söner.
    func advance(time: CGFloat, dt: CGFloat, pulse: CGFloat) {
        movers.forEach { $0(time, dt, pulse) }
    }

    private func add(_ texture: SKTexture, size: CGSize, at position: CGPoint, z: CGFloat = 0) -> SKSpriteNode {
        let node = SKSpriteNode(texture: texture, size: size)
        node.position = position
        node.zPosition = z
        addChild(node)
        return node
    }

    private var anywhere: CGPoint { CGPoint(x: .random(in: 0...size.width), y: .random(in: 0...size.height)) }

    // MARK: - Aslan: meşaleli gece maçı

    private func buildStadium() {
        let u = unit, size = size
        let beam = Drawing.texture(size: CGSize(width: 190, height: 560), scale: 1) { context in
            let cone = Drawing.polygon([CGPoint(x: 87, y: 0), CGPoint(x: 103, y: 0), CGPoint(x: 190, y: 560), CGPoint(x: 0, y: 560)])
            context.clipped(to: cone) {
                let light = UIColor(hex: 0xFFD98A)
                context.linear([light.withAlphaComponent(0.19), light.withAlphaComponent(0)], from: .zero, to: CGPoint(x: 0, y: 560))
            }
        }
        for (x, angle) in [(40.0, 0.5), (350, -0.5), (195, 0)] as [(CGFloat, CGFloat)] {
            let node = add(beam, size: CGSize(width: 190 * u, height: 560 * u), at: CGPoint(x: x * u, y: size.height + 30 * u))
            node.anchorPoint = CGPoint(x: 0.5, y: 1)
            node.blendMode = .add
            movers.append { time, _, _ in node.zRotation = -(angle + sin(time * 0.5 + x) * 0.08) }
        }

        let flare = Drawing.texture(size: CGSize(width: 200, height: 200), scale: 1) {
            let glow = UIColor(hex: 0xFF3A1C)
            $0.radial([UIColor(hex: 0xFF7A1C).withAlphaComponent(0.6), glow.withAlphaComponent(0.2), glow.withAlphaComponent(0)], center: CGPoint(x: 100, y: 100), radius: 100)
        }
        for (x, phase) in [(24.0, 0.0), (366, 2)] as [(CGFloat, CGFloat)] {
            let node = add(flare, size: CGSize(width: 380 * u, height: 380 * u), at: CGPoint(x: x * u, y: 44 * u), z: 1)
            node.blendMode = .add
            movers.append { time, _, pulse in node.setScale(1 + 0.12 * sin(time * 11 + phase) + 0.08 * sin(time * 17 + phase) + pulse) }
        }

        let ember = Drawing.texture(size: CGSize(width: 6, height: 6)) { $0.dot(3, 3, 2.6, UIColor(hex: 0xFFC04A)) }
        for _ in 0..<26 {
            let depth = CGFloat.random(in: 0.3...1), start = anywhere, phase = CGFloat.random(in: 0...(2 * .pi))
            let node = add(ember, size: CGSize(width: 3.8 * depth * u, height: 3.8 * depth * u), at: start, z: 1)
            movers.append { time, _, _ in
                let y = (start.y + time * 42 * depth * u).truncatingRemainder(dividingBy: size.height)
                node.position = CGPoint(x: start.x + sin(time + phase) * 14 * u, y: y)
                node.alpha = 0.7 * depth * (1 - y / size.height)
            }
        }

        for (row, hex) in [0x5E0818, 0x430511, 0x2B030B].enumerated() {
            let fan = Drawing.texture(size: CGSize(width: 26, height: 58)) { context in
                context.dot(13, 10, 9, UIColor(hex: UInt32(hex)))
                context.fill(roundedRect(0, 18, 26, 40, 10), UIColor(hex: UInt32(hex)))
            }
            for seat in 0..<15 {
                let x = CGFloat(seat) * 28 + CGFloat(row % 2) * 14 - 4
                let y = 17 - CGFloat(row) * 17, phase = CGFloat(seat) * 1.7 + CGFloat(row)
                let node = add(fan, size: CGSize(width: 26 * u, height: 58 * u), at: CGPoint(x: x * u, y: y * u), z: 2 + CGFloat(row))
                movers.append { time, _, pulse in
                    node.position.y = (y + abs(sin(time * 2.4 + phase)) * (4 + pulse * 10)) * u
                }
            }
        }
    }

    // MARK: - Kartal: karlı dağlar, süzülen tüyler

    private func buildFeathers() {
        let u = unit, size = size
        let feathers = [UIColor.white, UIColor(hex: 0x3B3C43)].map { color in
            Drawing.texture(size: CGSize(width: 40, height: 80)) { context in
                context.at(20, 38) { MascotArt.feather(context, length: 36, color: color, edge: MascotArt.ink.withAlphaComponent(0.33)) }
            }
        }
        for index in 0..<9 {
            let depth = CGFloat.random(in: 0.3...1), start = anywhere, phase = CGFloat.random(in: 0...(2 * .pi))
            let scale = (13 * depth + 5) / 36 * u
            let node = add(feathers[index % 2], size: CGSize(width: 40 * scale, height: 80 * scale), at: start)
            node.alpha = 0.55 * depth
            let span = size.height + 60
            movers.append { time, _, _ in
                let fallen = (start.y + time * 24 * depth * u).truncatingRemainder(dividingBy: span)
                node.position = CGPoint(x: start.x + sin(time * 0.8 + phase) * 34 * u, y: size.height + 30 - fallen)
                node.zRotation = -(sin(time * 0.8 + phase) * 0.9 + 1.2)
            }
        }
    }

    // MARK: - Kanarya: güneş, flamalar, kuşlar

    private func buildSun() {
        let u = unit, size = size
        // Işınların ucu ekranın dışında kalmalı.
        let reach = size.height * 2.1
        let rays = add(
            Drawing.texture(size: CGSize(width: 1000, height: 1000), scale: 1) {
                BackdropNode.drawRays($0, center: CGPoint(x: 500, y: 500), radius: 500, count: 14, color: .white)
            },
            size: CGSize(width: reach, height: reach), at: CGPoint(x: size.width / 2, y: size.height - 125 * u)
        )
        movers.append { time, _, pulse in
            rays.zRotation = -time * 0.06
            rays.alpha = 0.24 + pulse * 0.3
        }

        let stand = SKSpriteNode(color: MascotArt.navy, size: CGSize(width: size.width, height: 44 * u))
        stand.anchorPoint = .zero
        stand.zPosition = 1
        addChild(stand)
        let pennants = [UIColor(hex: 0xFFE100), .white].map { color in
            Drawing.texture(size: CGSize(width: 31, height: 24)) { $0.polygon(color, (0, 0), (31, 0), (15.5, 24)) }
        }
        for index in 0..<13 {
            let node = add(pennants[index % 2], size: CGSize(width: 31 * u, height: 24 * u), at: CGPoint(x: (CGFloat(index) * 31 + 9.5) * u, y: 0), z: 2)
            movers.append { time, _, _ in node.position.y = (34 + sin(time * 2 + CGFloat(index)) * 2) * u }
        }

        let art = BirdArt(color: UIColor(hex: 0xFFFBE0))
        for index in 0..<3 {
            let depth = CGFloat.random(in: 0.3...1), start = CGFloat(index) * 150 * u
            let bird = art.makeBird(size: (6 + depth * 3) * u)
            bird.position.y = size.height - (40 + depth * 22) * u
            bird.alpha = 0.8
            bird.zPosition = 1
            addChild(bird)
            let span = size.width + 80
            movers.append { time, _, _ in
                bird.position.x = (start + time * 30 * depth * u).truncatingRemainder(dividingBy: span) - 40
            }
        }
    }

    // MARK: - Fırtına: bulut, yağmur, dalga, şimşek

    private func buildStorm() {
        let u = unit, size = size
        if !UIAccessibility.isReduceMotionEnabled {
            let flash = SKSpriteNode(color: UIColor(hex: 0xBEE8FF), size: size)
            flash.position = CGPoint(x: size.width / 2, y: size.height / 2)
            addChild(flash)
            movers.append { _, _, pulse in flash.alpha = pulse * 0.3 }
        }

        let clouds = [0x2A0A1C, 0x38122A, 0x471A35].map { hex in
            Drawing.texture(size: CGSize(width: 156, height: 90)) { context in
                let path = UIBezierPath()
                for (x, y, r) in [(24.0, 50.0, 24.0), (62, 36, 34), (102, 48, 26), (134, 54, 16)] {
                    path.append(UIBezierPath(ovalIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)))
                }
                context.fill(path, UIColor(hex: UInt32(hex)))
            }
        }
        for index in 0..<5 {
            let start = CGFloat(index) * 113 * u, speed = (5 + CGFloat(index) * 2) * u, span = size.width + 220 * u
            let node = add(
                clouds[index % 3], size: CGSize(width: 156 * u, height: 90 * u),
                at: CGPoint(x: 0, y: size.height - (26 + CGFloat(index % 3) * 24) * u), z: 1
            )
            node.alpha = 0.82
            movers.append { time, _, _ in node.position.x = (start + time * speed).truncatingRemainder(dividingBy: span) - 110 * u }
        }

        let drop = Drawing.texture(size: CGSize(width: 6, height: 22)) { context in
            context.stroke(Drawing.path { path in
                path.move(to: CGPoint(x: 4.5, y: 1))
                path.addLine(to: CGPoint(x: 1, y: 21))
            }, UIColor(hex: 0xCDEAFF), width: 1.2)
        }
        for _ in 0..<60 {
            let depth = CGFloat.random(in: 0.3...1)
            let node = add(drop, size: CGSize(width: 6 * u, height: 22 * depth * u), at: anywhere, z: 1)
            node.alpha = 0.2
            movers.append { _, dt, _ in
                node.position.y -= 620 * depth * u * dt
                node.position.x -= 90 * depth * u * dt
                if node.position.y < -20 { node.position.y += size.height + 40 }
                if node.position.x < 0 { node.position.x += size.width }
            }
        }

        for (index, wave) in [(208.0, 0x1C5F92, 42.0), (144, 0x174F7F, -52), (72, 0x7A1230, 66), (62, 0x103F69, 66)].enumerated() {
            let (top, hex, speed) = wave, length: CGFloat = 240, depth: CGFloat = top + 16
            let texture = Drawing.texture(size: CGSize(width: 390 + length, height: depth), scale: 2) { context in
                context.at(0, 14) {
                    MascotArt.water(context, width: 390 + length, depth: depth, length: length, height: 9, color: UIColor(hex: UInt32(hex)), phase: index < 2 ? CGFloat(index) * 2 : 4)
                }
            }
            let node = add(texture, size: CGSize(width: (390 + length) * u, height: depth * u), at: .zero, z: 2 + CGFloat(index))
            node.anchorPoint = .zero
            movers.append { time, _, _ in
                let shift = (time * speed).truncatingRemainder(dividingBy: length)
                node.position.x = (speed > 0 ? shift - length : shift) * u
            }
        }
    }

    // MARK: - Sabit zemin

    /// Renk geçişinin üstüne çizilir; koordinatlar y aşağıdır.
    static func drawBase(_ theme: Theme, _ size: CGSize, _ context: CGContext) {
        let w = size.width, h = size.height, u = w / 390
        switch theme.id {
        case .nova, .jole, .kristal, .aslan, .firtina:
            break
        case .kartal:
            context.at(w / 2, h / 2, angle: -0.32) {
                for index in -7...7 {
                    let color = index.isMultiple(of: 2) ? MascotArt.ink.withAlphaComponent(0.04) : UIColor.white.withAlphaComponent(0.44)
                    context.fill(UIBezierPath(rect: CGRect(x: CGFloat(index) * 64 * u, y: -h, width: 64 * u, height: h * 2)), color)
                }
            }
            func ridge(_ hex: UInt32, _ alpha: CGFloat = 1, _ points: [(CGFloat, CGFloat)]) {
                let shape = Drawing.polygon(points.map { CGPoint(x: $0.0 * u, y: h - (844 - $0.1) * u) })
                context.fill(shape, UIColor(hex: hex).withAlphaComponent(alpha))
            }
            ridge(0xAEB1BC, 1, [(0, 760), (70, 690), (130, 735), (215, 660), (290, 730), (340, 700), (390, 745), (390, 844), (0, 844)])
            ridge(0xFFFFFF, 0.8, [(215, 660), (190, 683), (212, 678), (228, 690), (246, 688)])
            ridge(0xFFFFFF, 0.8, [(70, 690), (50, 710), (70, 706), (90, 706)])
            ridge(0x7F828E, 1, [(0, 800), (90, 752), (180, 800), (260, 765), (390, 812), (390, 844), (0, 844)])
        case .kanarya:
            for index in stride(from: 0, to: 7, by: 2) {
                context.fill(UIBezierPath(rect: CGRect(x: CGFloat(index) * w / 7, y: 0, width: w / 7, height: h)), UIColor.white.withAlphaComponent(0.19))
            }
        }
    }
}

/// Uçan küçük kanarya: gövde ve çırpan kanat ayrı dokudur.
struct BirdArt {
    private static let reach: CGFloat = 12
    private let body: SKTexture
    private let wing: SKTexture

    init(color: UIColor) {
        let r = Self.reach
        body = Drawing.texture(size: CGSize(width: r * 4, height: r * 4)) { context in
            context.at(r * 2, r * 2) { MascotArt.smallBird(context, size: r, color: color) }
        }
        wing = Drawing.texture(size: CGSize(width: r * 4, height: r * 4)) { context in
            context.at(r * 2, r * 2) { MascotArt.smallWing(context, size: r) }
        }
    }

    /// Sağa bakar; sola uçacaksa xScale -1 yapılır.
    func makeBird(size: CGFloat) -> SKSpriteNode {
        let side = size * 4
        let bird = SKSpriteNode(texture: body, size: CGSize(width: side, height: side))
        let feathers = SKSpriteNode(texture: wing, size: bird.size)
        feathers.position = CGPoint(x: -size * 0.1, y: size * 0.2)
        feathers.zPosition = 0.1
        bird.addChild(feathers)
        let down = SKAction.rotate(toAngle: 0.9, duration: 0.11), up = SKAction.rotate(toAngle: -0.9, duration: 0.11)
        feathers.run(.repeatForever(.sequence([down, up])))
        return bird
    }
}
