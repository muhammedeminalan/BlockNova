// Tepsideki parça. Hücreler bir kez oluşturulur; sürükleme sırasında sadece konum ve ölçek değişir.

import SpriteKit

final class PieceNode: SKNode {
    let slot: Int
    let type: BlockShapeType
    let shape: BlockShape

    private let home: CGPoint
    private let trayScale: CGFloat
    private static let motionKey = "motion"

    init(slot: Int, type: BlockShapeType, metrics: SceneMetrics, textures: TileTextures) {
        self.slot = slot
        self.type = type
        shape = type.shape
        home = metrics.slotCenter(slot)
        trayScale = metrics.trayScale(for: type.shape)
        super.init()

        let cell = metrics.cell
        for point in shape.cells {
            let sprite = SKSpriteNode(texture: textures.tile(for: type))
            sprite.position = CGPoint(
                x: (CGFloat(point.col) - CGFloat(shape.colSpan - 1) / 2) * cell,
                y: (CGFloat(shape.rowSpan - 1) / 2 - CGFloat(point.row)) * cell
            )
            addChild(sprite)
        }
        position = home
        zPosition = SceneLayer.tray
        setScale(trayScale)
    }

    @available(*, unavailable)
    required init?(coder aDecoder: NSCoder) { fatalError("init(coder:) desteklenmez") }

    /// Sol üst hücrenin merkezi; yerleştirme hesabı buradan yapılır.
    func originCellCenter(cell: CGFloat) -> CGPoint {
        CGPoint(
            x: position.x - CGFloat(shape.colSpan - 1) / 2 * cell,
            y: position.y + CGFloat(shape.rowSpan - 1) / 2 * cell
        )
    }

    func appear(after delay: TimeInterval) {
        alpha = 0
        setScale(trayScale * 0.7)
        let grow = SKAction.scale(to: trayScale, duration: 0.22)
        grow.timingMode = .easeOut
        run(.sequence([.wait(forDuration: delay), .group([.fadeIn(withDuration: 0.16), grow])]), withKey: Self.motionKey)
    }

    func beginDrag() {
        // Geri dönüş animasyonu sürüyorsa durdurulur; yoksa parça parmakla çekişir.
        removeAction(forKey: Self.motionKey)
        alpha = 1
        zPosition = SceneLayer.drag
        run(.scale(to: 1.04, duration: 0.08), withKey: Self.motionKey)
    }

    func returnHome() {
        zPosition = SceneLayer.tray
        let move = SKAction.move(to: home, duration: 0.18)
        move.timingMode = .easeOut
        run(.group([move, .scale(to: trayScale, duration: 0.18)]), withKey: Self.motionKey)
    }
}
