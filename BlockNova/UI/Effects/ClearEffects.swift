// Çizgi kırılma animasyonu. Yalnızca görseldir; oyunun durumunu değiştirmez.
//
// Kırılma, konan parçadan dışarı doğru dalga gibi yayılır. Her tema bloğu kendi tarzında yok eder;
// tek dosyada tek tema: ClearEffects+Nova, +Jole, +Aslan...

import SpriteKit

final class ClearEffects {
    let theme: Theme
    let metrics: SceneMetrics
    let textures: TileTextures
    let particles = ParticleField()
    let art = EffectTextures()
    let reduceMotion = UIAccessibility.isReduceMotionEnabled
    /// Hızlar ve boylar 44 pt'lik hücreye göre yazıldı; büyük ekranda orantılı büyür.
    let unit: CGFloat

    unowned let board: BoardNode
    private unowned let backdrop: BackdropNode

    init(theme: Theme, metrics: SceneMetrics, textures: TileTextures, board: BoardNode, backdrop: BackdropNode) {
        self.theme = theme
        self.metrics = metrics
        self.textures = textures
        self.board = board
        self.backdrop = backdrop
        unit = metrics.cell / 44
        // Parçacıklar tahtayla aynı koordinatları kullanır ama onunla birlikte sarsılmaz.
        particles.position = metrics.boardCenter
        particles.zPosition = SceneLayer.effects
    }

    /// Skor yazısının tahta koordinatındaki yeri.
    var scorePosition: CGPoint {
        CGPoint(x: metrics.scoreCenter.x - metrics.boardCenter.x, y: metrics.scoreCenter.y - metrics.boardCenter.y)
    }

    private var dieDuration: TimeInterval {
        switch theme.id {
        case .nova: 0.24
        case .jole: 0.34
        case .kristal, .aslan: 0.36
        case .kartal, .kanarya: 0.3
        case .firtina: 0.32
        }
    }

    func duration(of outcome: MoveOutcome) -> TimeInterval {
        (delays(for: outcome).max() ?? 0) + dieDuration + 0.25
    }

    func play(_ outcome: MoveOutcome) {
        let count = outcome.lines.count
        let sprites = board.detachTiles(at: outcome.cleared.map(\.point))
        for ((sprite, tile), delay) in zip(zip(sprites, outcome.cleared), delays(for: outcome)) {
            let burst = SKAction.run { [weak self] in self?.burst(tile, lineCount: count) }
            sprite.run(.sequence([.wait(forDuration: delay), dying(sprite, tile.type), burst, .removeFromParent()]))
        }

        sweep(outcome.lines)
        particles.run(.sequence([.wait(forDuration: 0.3), .run { [weak self] in
            guard let self else { return }
            backdrop.react(lineCount: count)
            if !reduceMotion { board.shake(CGFloat(count) * 4 * unit) }
            if outcome.didClearBoard {
                celebrate(lineCount: 4)
            } else if count > 1 {
                celebrate(lineCount: count)
            }
        }]))
    }

    private func delays(for outcome: MoveOutcome) -> [TimeInterval] {
        let rows = outcome.placed.map { Double($0.point.row) }, cols = outcome.placed.map { Double($0.point.col) }
        let row = rows.reduce(0, +) / Double(max(1, rows.count)), col = cols.reduce(0, +) / Double(max(1, cols.count))
        return outcome.cleared.map { hypot(Double($0.point.row) - row, Double($0.point.col) - col) * 0.035 }
    }

    // MARK: - Temaya göre

    /// Bloklar yok olmadan önce çizginin üstünden geçen iz.
    private func sweep(_ lines: CompletedLines) {
        switch theme.id {
        case .nova: sendBeams(along: lines)
        case .jole, .kristal: break
        case .aslan: slash(along: lines)
        case .kartal: blowWind(along: lines)
        case .kanarya: flashBand(along: lines)
        case .firtina: rollWave(along: lines)
        }
    }

    private func dying(_ sprite: SKSpriteNode, _ type: BlockShapeType) -> SKAction {
        switch theme.id {
        case .nova: ignite(sprite, dieDuration)
        case .jole: squash(sprite, dieDuration)
        case .kristal: fracture(sprite, dieDuration)
        case .aslan: tear(sprite, type, dieDuration)
        case .kartal: blowAway(sprite, dieDuration)
        case .kanarya: hop(sprite, dieDuration)
        case .firtina: melt(sprite, dieDuration)
        }
    }

    private func burst(_ tile: MoveOutcome.Tile, lineCount: Int) {
        let center = board.position(of: tile.point)
        switch theme.id {
        case .nova: supernova(at: center, color: theme.color(for: tile.type), lineCount: lineCount)
        case .jole: pop(at: tile.point, center: center, color: theme.color(for: tile.type), lineCount: lineCount)
        case .kristal: shatter(at: center, type: tile.type, lineCount: lineCount)
        case .aslan: throwHalves(at: center, type: tile.type, lineCount: lineCount)
        case .kartal: scatterFeathers(at: center, color: theme.color(for: tile.type), lineCount: lineCount)
        case .kanarya: releaseBird(at: center, type: tile.type)
        case .firtina: splash(at: center, type: tile.type, lineCount: lineCount)
        }
    }

    private func celebrate(lineCount: Int) {
        switch theme.id {
        case .nova: shockwave()
        case .jole: confettiRain()
        case .kristal: coinFountain()
        case .aslan: lightFlares(lineCount: lineCount)
        case .kartal: flyEagle(lineCount: lineCount)
        case .kanarya: throwStreamers(lineCount: lineCount)
        case .firtina: strikeLightning(lineCount: lineCount)
        }
    }

    // MARK: - Ortak parçalar

    /// Kırılan her çizginin ortası ve yönü.
    func lanes(of lines: CompletedLines) -> [(center: CGPoint, rotation: CGFloat)] {
        let middle = CGFloat(GameBoard.size - 1) / 2
        return lines.rows.map { (CGPoint(x: 0, y: (middle - CGFloat($0)) * metrics.cell), CGFloat(0)) }
            + lines.cols.map { (CGPoint(x: (CGFloat($0) - middle) * metrics.cell, y: 0), CGFloat.pi / 2) }
    }

    /// Ekranın sol alt köşesinin tahta koordinatındaki yeri.
    var screenOrigin: CGPoint { CGPoint(x: -metrics.boardCenter.x, y: -metrics.boardCenter.y) }

    func flash(_ color: UIColor, alpha: CGFloat) {
        guard !reduceMotion else { return }
        let flash = SKSpriteNode(color: color, size: metrics.size)
        flash.position = CGPoint(x: screenOrigin.x + metrics.size.width / 2, y: screenOrigin.y + metrics.size.height / 2)
        flash.alpha = alpha
        particles.addChild(flash)
        flash.run(.sequence([.fadeOut(withDuration: 0.4), .removeFromParent()]))
    }

    func sprite(_ texture: SKTexture, size: CGFloat, color: UIColor? = nil, at position: CGPoint, additive: Bool = false) -> SKSpriteNode {
        let sprite = SKSpriteNode(texture: texture, size: CGSize(width: size, height: size))
        sprite.position = position
        if let color {
            sprite.color = color
            sprite.colorBlendFactor = 1
        }
        if additive { sprite.blendMode = .add }
        return sprite
    }

    func ring(at center: CGPoint, from start: CGFloat, to end: CGFloat, color: UIColor, duration: TimeInterval, isWave: Bool = false) {
        let ring = sprite(isWave ? art.wave : art.ring, size: end * 2 * unit, color: color, at: center, additive: isWave)
        ring.setScale(start / end)
        let grow = SKAction.scale(to: 1, duration: duration)
        grow.timingMode = .easeOut
        particles.addChild(ring)
        ring.run(.sequence([.group([grow, .fadeOut(withDuration: duration)]), .removeFromParent()]))
    }

    func randomVelocity(_ speed: ClosedRange<CGFloat>) -> CGVector {
        let angle = CGFloat.random(in: 0..<(2 * .pi)), speed = CGFloat.random(in: speed) * unit
        return CGVector(dx: cos(angle) * speed, dy: sin(angle) * speed)
    }
}
