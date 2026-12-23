// Sahnenin kullandığı dokular bir kez çizilip saklanır. Tek sprite = tek doku.

import SpriteKit

final class TileTextures {
    let theme: Theme
    let tileSize: CGFloat
    private var tiles: [Int: SKTexture] = [:]
    private var fractures: [Int: [Shard]] = [:]
    private var tears: [Int: [SKTexture]] = [:]

    /// Kırılan taşın bir parçası; `offset` bloğun merkezine göredir (y yukarı).
    struct Shard {
        let texture: SKTexture
        let offset: CGPoint
    }

    init(theme: Theme, tileSize: CGFloat) {
        self.theme = theme
        self.tileSize = tileSize
    }

    func tile(for type: BlockShapeType) -> SKTexture {
        let index = Theme.colorIndex(for: type)
        if let cached = tiles[index] { return cached }
        let texture = SKTexture(image: TileArt.image(theme, color: index, side: tileSize))
        tiles[index] = texture
        return texture
    }

    /// Bloğun üstüne binen beyaz parıltı; istenirse renklendirilir.
    private(set) lazy var highlight = Drawing.texture(size: CGSize(width: tileSize, height: tileSize)) { [tileSize, theme] context in
        let inset = tileSize * 0.045
        let radius: CGFloat = switch theme.id {
        case .nova: 0.22
        case .jole: 0.32
        case .kristal: 0.14
        case .aslan: 0.17
        case .kartal: 0.09
        case .kanarya: 0.3
        case .firtina: 0.22
        }
        context.fill(roundedRect(inset, inset, tileSize - inset * 2, tileSize - inset * 2, tileSize * radius), .white)
    }

    /// Jöle bloklar kırılırken şaşırır.
    private(set) lazy var surprisedFace = Drawing.texture(size: CGSize(width: tileSize, height: tileSize)) { [tileSize] context in
        let s = tileSize, dark = UIColor(hex: 0x2A1A4D)
        func circle(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ color: UIColor) {
            context.fill(UIBezierPath(ovalIn: CGRect(x: s * (0.5 + x - r), y: s * (0.5 + y - r), width: s * r * 2, height: s * r * 2)), color)
        }
        for eye in [-0.17, 0.17] {
            circle(eye, -0.02, 0.12, .white)
            circle(eye, -0.03, 0.06, dark)
        }
        circle(0, 0.22, 0.075, dark)
    }

    // MARK: - Aslan'ın pençesi

    /// Çapraz yırtılmış bloğun sol ve sağ yarısı; ikisi de tam blok boyundadır.
    func halves(for type: BlockShapeType) -> [SKTexture] {
        let index = Theme.colorIndex(for: type)
        if let cached = tears[index] { return cached }
        let s = tileSize
        let halves = [0, s].map { edge in
            Drawing.texture(size: CGSize(width: s, height: s)) { context in
                let half = Drawing.polygon([CGPoint(x: edge, y: 0), CGPoint(x: s * 0.6, y: 0), CGPoint(x: s * 0.4, y: s), CGPoint(x: edge, y: s)])
                context.clipped(to: half) { TileArt.draw(theme, color: index, side: s, in: context) }
            }
        }
        tears[index] = halves
        return halves
    }

    private(set) lazy var clawMarks = Drawing.texture(size: CGSize(width: tileSize, height: tileSize)) { [tileSize] context in
        let s = tileSize
        for x in [0.32, 0.57, 0.82] {
            let mark = Drawing.polygon([
                CGPoint(x: s * (x + 0.08), y: s * 0.08), CGPoint(x: s * (x - 0.07), y: s * 0.5),
                CGPoint(x: s * (x - 0.24), y: s * 0.94), CGPoint(x: s * (x - 0.15), y: s * 0.48),
            ])
            context.fill(mark, UIColor(hex: 0xFFE7A8), glow: s * 0.06)
        }
    }

    // MARK: - Kristal kırığı

    private static let crackCenter = CGPoint(x: 0.46, y: 0.55)
    private static let crackEdge: [CGPoint] = [
        CGPoint(x: 0.95, y: 0.42), CGPoint(x: 0.88, y: 0.9), CGPoint(x: 0.5, y: 0.95), CGPoint(x: 0.12, y: 0.86),
        CGPoint(x: 0.05, y: 0.48), CGPoint(x: 0.16, y: 0.1), CGPoint(x: 0.46, y: 0.05), CGPoint(x: 0.84, y: 0.13),
    ]

    private(set) lazy var crack = Drawing.texture(size: CGSize(width: tileSize, height: tileSize)) { [tileSize] context in
        let s = tileSize
        let path = UIBezierPath()
        for (index, edge) in Self.crackEdge.enumerated() {
            let bend = index.isMultiple(of: 2) ? 0.05 : -0.05
            path.move(to: CGPoint(x: Self.crackCenter.x * s, y: Self.crackCenter.y * s))
            path.addLine(to: CGPoint(
                x: (Self.crackCenter.x + (edge.x - Self.crackCenter.x) * 0.55 + bend) * s,
                y: (Self.crackCenter.y + (edge.y - Self.crackCenter.y) * 0.55 - bend) * s
            ))
            path.addLine(to: CGPoint(x: edge.x * s, y: edge.y * s))
        }
        context.stroke(path, UIColor(hex: 0xFFFDF5), width: max(1.2, s * 0.038))
    }

    func shards(for type: BlockShapeType) -> [Shard] {
        let index = Theme.colorIndex(for: type)
        if let cached = fractures[index] { return cached }
        let side = tileSize
        let shards = Self.crackEdge.indices.map { edge in
            let corners = [Self.crackCenter, Self.crackEdge[edge], Self.crackEdge[(edge + 1) % Self.crackEdge.count]]
                .map { CGPoint(x: $0.x * side, y: $0.y * side) }
            let wedge = Drawing.polygon(corners)
            let bounds = wedge.bounds.insetBy(dx: -1, dy: -1)
            let texture = Drawing.texture(size: bounds.size) { context in
                context.translateBy(x: -bounds.minX, y: -bounds.minY)
                context.clipped(to: wedge) { TileArt.draw(theme, color: index, side: side, in: context) }
                context.stroke(wedge, UIColor.white.withAlphaComponent(0.69), width: 1)
            }
            return Shard(texture: texture, offset: CGPoint(x: bounds.midX - side / 2, y: side / 2 - bounds.midY))
        }
        fractures[index] = shards
        return shards
    }

    /// Dokuları baştan çizer ki ilk kırılmada kare düşmesin.
    func warmUp() {
        for type in BlockShapeType.allCases {
            _ = tile(for: type)
            if theme.id == .kristal { _ = shards(for: type) }
            if theme.id == .aslan { _ = halves(for: type) }
        }
        switch theme.id {
        case .nova: _ = highlight
        case .jole: _ = (highlight, surprisedFace)
        case .kristal: _ = (highlight, crack)
        case .aslan: _ = (highlight, clawMarks)
        case .kartal, .kanarya, .firtina: _ = highlight
        }
    }
}
