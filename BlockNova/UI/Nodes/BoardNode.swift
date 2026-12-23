// Tahtanın görüntüsü. Oyun verisi tutmaz; kendisine söyleneni çizer.

import SpriteKit

final class BoardNode: SKNode {
    enum Ghost: Equatable {
        case none
        case blocked([GridPoint])
        case fits(BlockShapeType, [GridPoint], completing: CompletedLines)
    }

    private let metrics: SceneMetrics
    private let textures: TileTextures
    /// Sarsıntı yalnızca bunu oynatır; tahtanın konumu, dolayısıyla yerleştirme hesabı değişmez.
    private let content = SKNode()
    private var tiles: [GridPoint: SKSpriteNode] = [:]
    private var ghostSprites: [SKNode] = []
    private var ghost = Ghost.none

    private static let bounceKey = "bounce"

    init(metrics: SceneMetrics, textures: TileTextures) {
        self.metrics = metrics
        self.textures = textures
        super.init()

        addChild(content)
        content.addChild(SKSpriteNode(texture: SKTexture(image: TileArt.board(textures.theme, cell: metrics.cell))))
        position = metrics.boardCenter
        zPosition = SceneLayer.board
    }

    @available(*, unavailable)
    required init?(coder aDecoder: NSCoder) { fatalError("init(coder:) desteklenmez") }

    // MARK: - Koordinatlar

    func position(of point: GridPoint) -> CGPoint {
        let center = CGFloat(GameBoard.size - 1) / 2
        return CGPoint(
            x: (CGFloat(point.col) - center) * metrics.cell,
            y: (center - CGFloat(point.row)) * metrics.cell
        )
    }

    /// Sahne konumuna en yakın hücre; tahta dışında olabilir.
    func nearestPoint(toScenePosition scenePosition: CGPoint) -> GridPoint {
        let center = CGFloat(GameBoard.size - 1) / 2
        let x = scenePosition.x - position.x
        let y = scenePosition.y - position.y
        return GridPoint(
            row: Int((center - y / metrics.cell).rounded()),
            col: Int((center + x / metrics.cell).rounded())
        )
    }

    // MARK: - Bloklar

    func render(_ board: GameBoard) {
        tiles.values.forEach { $0.removeFromParent() }
        tiles.removeAll()
        for point in GameBoard.allPoints {
            if let type = board[point] { addTile(type, at: point) }
        }
    }

    /// `offset`: parçanın bırakıldığı yerin hücresine uzaklığı. Bloklar oradan yerine kayar.
    func place(_ placed: [MoveOutcome.Tile], from offset: CGVector) {
        for tile in placed {
            let sprite = addTile(tile.type, at: tile.point)
            let home = sprite.position
            sprite.position = CGPoint(x: home.x + offset.dx, y: home.y + offset.dy)
            let settle = SKAction.move(to: home, duration: 0.08)
            settle.timingMode = .easeOut
            sprite.run(settle)
            if textures.theme.id == .jole {
                jiggle(sprite, strength: 0.2)
            } else {
                sprite.run(.sequence([.scale(to: 1.16, duration: 0.09), .scale(to: 1, duration: 0.13)]), withKey: Self.bounceKey)
            }
        }
    }

    /// Blokları tahtadan ayırıp efekte verir. Hücreler hemen boşalır;
    /// patlama sürerken aynı yere yeni parça konabilir.
    func detachTiles(at points: [GridPoint]) -> [SKSpriteNode] {
        points.compactMap { point in
            guard let sprite = tiles.removeValue(forKey: point) else { return nil }
            sprite.removeAllActions()
            sprite.setScale(1)
            sprite.position = position(of: point)
            sprite.zPosition = 6
            return sprite
        }
    }

    @discardableResult
    private func addTile(_ type: BlockShapeType, at point: GridPoint) -> SKSpriteNode {
        tiles[point]?.removeFromParent()
        let sprite = SKSpriteNode(texture: textures.tile(for: type))
        sprite.position = position(of: point)
        sprite.zPosition = 2
        content.addChild(sprite)
        tiles[point] = sprite
        return sprite
    }

    // MARK: - Tepkiler

    func shake(_ amount: CGFloat) {
        let duration = 0.4
        content.run(.sequence([
            .customAction(withDuration: duration) { node, elapsed in
                let reach = amount * exp(-elapsed * 9)
                node.position = CGPoint(x: .random(in: -1...1) * reach, y: .random(in: -1...1) * reach)
            },
            .move(to: .zero, duration: 0),
        ]), withKey: "shake")
    }

    /// Patlayan bloğun komşuları sallanır.
    func wobble(around point: GridPoint) {
        for row in -1...1 {
            for col in -1...1 {
                if let sprite = tiles[point + GridPoint(row: row, col: col)] { jiggle(sprite, strength: 0.14) }
            }
        }
    }

    private func jiggle(_ sprite: SKSpriteNode, strength: CGFloat) {
        let duration = 0.6
        sprite.run(.sequence([
            .customAction(withDuration: duration) { node, elapsed in
                let left = 1 - elapsed / CGFloat(duration)
                let stretch = sin(left * 16) * left * strength
                node.xScale = 1 + stretch
                node.yScale = 1 - stretch
            },
            .scale(to: 1, duration: 0),
        ]), withKey: Self.bounceKey)
    }

    // MARK: - Önizleme

    func show(_ newGhost: Ghost) {
        guard newGhost != ghost else { return }
        ghost = newGhost
        ghostSprites.forEach { $0.removeFromParent() }
        ghostSprites.removeAll()

        switch newGhost {
        case .none:
            break
        case .blocked(let points):
            for point in points {
                let sprite = SKSpriteNode(texture: textures.highlight)
                sprite.color = UIColor(hex: 0xFF3D47)
                sprite.colorBlendFactor = 1
                sprite.alpha = 0.4
                addGhost(sprite, at: point)
            }
        case .fits(let type, let points, let lines):
            let completing = lines.cells
            for point in points where !completing.contains(point) {
                let sprite = SKSpriteNode(texture: textures.tile(for: type))
                sprite.alpha = 0.42
                addGhost(sprite, at: point)
            }
            // Kırılacak çizgiler elindeki parçanın rengine bürünüp nabız gibi atar.
            for point in completing { addGhost(completingTile(type), at: point) }
        }
    }

    private func completingTile(_ type: BlockShapeType) -> SKSpriteNode {
        let sprite = SKSpriteNode(texture: textures.tile(for: type))
        let light = SKSpriteNode(texture: textures.highlight)
        light.alpha = 0.1
        sprite.addChild(light)
        light.run(.repeatForever(.sequence([.fadeAlpha(to: 0.4, duration: 0.22), .fadeAlpha(to: 0.1, duration: 0.22)])))
        sprite.run(.repeatForever(.sequence([.scale(to: 1.05, duration: 0.22), .scale(to: 0.97, duration: 0.22)])))
        return sprite
    }

    private func addGhost(_ sprite: SKNode, at point: GridPoint) {
        sprite.position = position(of: point)
        sprite.zPosition = 3
        content.addChild(sprite)
        ghostSprites.append(sprite)
    }
}
