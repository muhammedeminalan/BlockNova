// Ana ekrandaki aslan, kartal, kanarya ve taka. Parçalar MascotArt'tan gelir, burada canlanır.

import SpriteKit

final class MascotNode: SKNode {
    private var movers: [(CGFloat) -> Void] = []

    init(theme: Theme) {
        super.init()
        switch theme.id {
        case .nova, .jole, .kristal: break
        case .aslan: buildLion()
        case .kartal: buildEagle()
        case .kanarya: buildCanary()
        case .firtina: buildBoat()
        }
    }

    @available(*, unavailable)
    required init?(coder aDecoder: NSCoder) { fatalError("init(coder:) desteklenmez") }

    func advance(to time: CGFloat) { movers.forEach { $0(time) } }

    /// Çizimin başlangıç noktası düğümün konumuna gelir; `x` ve `y` çizimdeki gibi y aşağıdır.
    @discardableResult
    private func part(_ side: CGFloat, x: CGFloat = 0, y: CGFloat = 0, z: CGFloat, in parent: SKNode? = nil, _ draw: (CGContext) -> Void) -> SKSpriteNode {
        let node = SKSpriteNode(texture: Drawing.texture(size: CGSize(width: side, height: side)) { context in
            context.at(side / 2, side / 2) { draw(context) }
        })
        node.position = CGPoint(x: x, y: -y)
        node.zPosition = z
        (parent ?? self).addChild(node)
        return node
    }

    private func addEyes(_ id: Theme.ID, x: CGFloat, y: CGFloat, radius: CGFloat, z: CGFloat, in parent: SKNode? = nil) {
        for side in [-x, x] {
            let eye = part(radius * 3, x: side, y: y, z: z, in: parent) { MascotArt.eye($0, radius: radius, color: MascotArt.eyeColor(id)) }
            movers.append { time in eye.yScale = sin(time * 1.2) > 0.985 ? 0.15 : 1 }
        }
    }

    private func buildLion() {
        for layer in 0..<MascotArt.maneLayers {
            let mane = part(260, z: CGFloat(layer)) { MascotArt.mane($0, layer: layer) }
            movers.append { time in
                mane.setScale(1 + sin(time * 2) * 0.02)
                mane.zRotation = sin(time * 1.6 + CGFloat(layer) * 1.3) * 0.035
            }
        }
        part(160, z: 3) { MascotArt.lionFace($0) }
        addEyes(.aslan, x: 28, y: -14, radius: 9, z: 4)
    }

    private func buildEagle() {
        for side in [-1.0, 1.0] as [CGFloat] {
            let wing = part(270, x: side * 28, y: 22, z: 0) { MascotArt.eagleWing($0, side: side) }
            movers.append { time in wing.zRotation = -side * (sin(time * 2.2) * 0.16 - 0.06) }
        }
        part(200, z: 1) { MascotArt.eagleBody($0) }
        addEyes(.kartal, x: 18.5, y: -39, radius: 8, z: 2)
    }

    private func buildCanary() {
        // Sarı kuş sarı zeminde kaybolmasın.
        part(300, z: 0) { context in
            context.radial([UIColor.white.withAlphaComponent(0.93), UIColor.white.withAlphaComponent(0.6), UIColor.white.withAlphaComponent(0)], center: .zero, radius: 150)
        }
        part(270, z: 1) { MascotArt.perch($0) }

        let bird = SKNode()
        bird.zPosition = 2
        addChild(bird)
        movers.append { time in bird.position.y = abs(sin(time * 2.6)) * 7 }
        part(260, z: 0, in: bird) { MascotArt.canaryTail($0) }
        for side in [-1.0, 1.0] as [CGFloat] {
            let wing = part(170, x: side * 62, y: 6, z: 1, in: bird) { MascotArt.canaryWing($0, side: side) }
            movers.append { time in wing.zRotation = -side * (0.25 - sin(time * 5.2) * 0.28) }
        }
        part(230, z: 2, in: bird) { MascotArt.canaryBody($0) }
        let jaw = part(50, z: 3, in: bird) { MascotArt.lowerBeak($0) }
        movers.append { time in jaw.position.y = -max(0, sin(time * 4)) * 6 }
        part(50, z: 4, in: bird) { MascotArt.upperBeak($0) }
        addEyes(.kanarya, x: 31, y: -20, radius: 11, z: 5, in: bird)

        for (x, phase) in [(-122.0, 0.0), (118, 0.5)] as [(CGFloat, CGFloat)] {
            let note = part(50, z: 8) { MascotArt.musicNote($0) }
            movers.append { time in
                let progress = (time * 0.35 + phase).truncatingRemainder(dividingBy: 1)
                note.alpha = sin(progress * .pi)
                note.position = CGPoint(x: x + sin(progress * 9) * 7, y: 20 + progress * 70)
            }
        }
    }

    private func buildBoat() {
        let boat = part(280, z: 0) { MascotArt.boat($0) }
        movers.append { time in
            boat.position.y = -8 - sin(time * 1.5 + 1) * 5
            boat.zRotation = -sin(time * 1.5) * 0.07
        }

        let pool = MascotArt.boatPool
        let mask = SKSpriteNode(texture: Drawing.texture(size: pool.size) {
            $0.fill(UIBezierPath(ovalIn: CGRect(origin: .zero, size: pool.size)), .white)
        })
        mask.position = CGPoint(x: pool.midX, y: -pool.midY)
        let sea = SKCropNode()
        sea.maskNode = mask
        sea.zPosition = 1
        addChild(sea)
        let length = MascotArt.boatWaveLength, size = CGSize(width: 300 + length, height: 100)
        for (index, wave) in MascotArt.boatWaves.enumerated() {
            let water = SKSpriteNode(texture: Drawing.texture(size: size) { context in
                context.at(0, 12) {
                    MascotArt.water(context, width: size.width, depth: 88, length: length, height: 7, color: UIColor(hex: wave.color), phase: CGFloat(index) * 2)
                }
            })
            water.anchorPoint = CGPoint(x: 0, y: 1)
            water.zPosition = CGFloat(index)
            sea.addChild(water)
            movers.append { time in
                let shift = (time * 46).truncatingRemainder(dividingBy: length)
                water.position = CGPoint(x: -150 + (index == 1 ? -shift : shift - length), y: 12 - wave.y)
            }
        }
    }
}
