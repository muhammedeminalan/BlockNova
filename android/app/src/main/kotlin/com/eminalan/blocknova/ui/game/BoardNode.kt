// Tahtanın ve tepsideki parçanın görüntüsü. Oyun verisi tutmazlar; kendilerine söyleneni çizerler.
// iOS: UI/Nodes/BoardNode.swift, PieceNode.swift

package com.eminalan.blocknova.ui.game

import com.eminalan.blocknova.engine.Action
import com.eminalan.blocknova.engine.Easing
import com.eminalan.blocknova.engine.Node
import com.eminalan.blocknova.engine.SpriteNode
import com.eminalan.blocknova.engine.hex
import com.eminalan.blocknova.game.BlockShapeType
import com.eminalan.blocknova.game.CompletedLines
import com.eminalan.blocknova.game.GameBoard
import com.eminalan.blocknova.game.GridPoint
import com.eminalan.blocknova.game.MoveOutcome
import com.eminalan.blocknova.ui.theme.Theme
import com.eminalan.blocknova.ui.theme.TileArt
import com.eminalan.blocknova.ui.theme.TileTextures
import com.eminalan.blocknova.ui.theme.between
import kotlin.math.exp
import kotlin.math.sin
import kotlin.random.Random

/** Sürüklenen parçanın tahtadaki önizlemesi. */
sealed interface Ghost {
    data object None : Ghost
    data class Blocked(val points: List<GridPoint>) : Ghost
    data class Fits(val type: BlockShapeType, val points: List<GridPoint>, val completing: CompletedLines) : Ghost
}

class BoardNode(private val metrics: SceneMetrics, private val textures: TileTextures) : Node() {
    /** Sarsıntı yalnızca bunu oynatır; tahtanın konumu, dolayısıyla yerleştirme hesabı değişmez. */
    private val content = Node()
    private val tiles = mutableMapOf<GridPoint, SpriteNode>()
    private val ghostSprites = mutableListOf<SpriteNode>()
    private var ghost: Ghost = Ghost.None

    init {
        moveTo(metrics.boardCenterX, metrics.boardCenterY)
        addChild(content)
        content.addChild(SpriteNode(TileArt.board(textures.theme, metrics.cell)))
    }

    fun render(board: GameBoard) {
        tiles.values.forEach { it.removeFromParent() }
        tiles.clear()
        for (point in GameBoard.allPoints) board[point]?.let { addTile(it, point) }
    }

    /** `dx`, `dy`: parçanın bırakıldığı yerin hücresine uzaklığı. Bloklar oradan yerine kayar. */
    fun place(placed: List<MoveOutcome.Tile>, dx: Float, dy: Float) {
        for (tile in placed) {
            val sprite = addTile(tile.type, tile.point)
            val homeX = sprite.x
            val homeY = sprite.y
            sprite.moveTo(homeX + dx, homeY + dy)
            sprite.run(Action.moveTo(homeX, homeY, 0.08f, Easing.OUT))
            if (textures.theme.id == Theme.ID.JOLE) {
                jiggle(sprite, strength = 0.2f)
            } else {
                sprite.run(Action.sequence(Action.scaleTo(1.16f, 0.09f), Action.scaleTo(1f, 0.13f)), BOUNCE)
            }
        }
    }

    /**
     * Bloğu tahtadan ayırıp efekte verir. Hücre hemen boşalır;
     * patlama sürerken aynı yere yeni parça konabilir.
     */
    fun detachTile(point: GridPoint): SpriteNode? = tiles.remove(point)?.also {
        it.removeAllActions()
        it.setScale(1f)
        it.moveTo(metrics.cellX(point.col), metrics.cellY(point.row))
        it.z = 6f
    }

    private fun addTile(type: BlockShapeType, point: GridPoint): SpriteNode {
        tiles.remove(point)?.removeFromParent()
        val sprite = SpriteNode(textures.tile(type))
        sprite.moveTo(metrics.cellX(point.col), metrics.cellY(point.row))
        sprite.z = 2f
        content.addChild(sprite)
        tiles[point] = sprite
        return sprite
    }

    fun shake(amount: Float) {
        content.run(
            Action.sequence(
                Action.custom(0.4f) { node, elapsed ->
                    val reach = amount * exp(-elapsed * 9)
                    node.moveTo(Random.between(-1f, 1f) * reach, Random.between(-1f, 1f) * reach)
                },
                Action.moveTo(0f, 0f, 0f),
            ),
            key = "shake",
        )
    }

    /** Patlayan bloğun komşuları sallanır. */
    fun wobble(point: GridPoint) {
        for (row in -1..1) for (col in -1..1) tiles[point + GridPoint(row, col)]?.let { jiggle(it, strength = 0.14f) }
    }

    private fun jiggle(sprite: SpriteNode, strength: Float) {
        val duration = 0.6f
        val shake = Action.custom(duration) { node, elapsed ->
            val left = 1 - elapsed / duration
            val stretch = sin(left * 16) * left * strength
            node.scaleX = 1 + stretch
            node.scaleY = 1 - stretch
        }
        sprite.run(Action.sequence(shake, Action.scaleTo(1f, 0f)), BOUNCE)
    }

    fun show(newGhost: Ghost) {
        if (newGhost == ghost) return
        ghost = newGhost
        ghostSprites.forEach { it.removeFromParent() }
        ghostSprites.clear()
        when (newGhost) {
            Ghost.None -> Unit
            is Ghost.Blocked -> for (point in newGhost.points) {
                val sprite = SpriteNode(textures.highlight)
                sprite.color = hex(0xFF3D47)
                sprite.alpha = 0.4f
                addGhost(sprite, point)
            }
            is Ghost.Fits -> {
                val completing = newGhost.completing.cells
                for (point in newGhost.points) {
                    if (point in completing) continue
                    val sprite = SpriteNode(textures.tile(newGhost.type))
                    sprite.alpha = 0.42f
                    addGhost(sprite, point)
                }
                // Kırılacak çizgiler elindeki parçanın rengine bürünüp nabız gibi atar.
                for (point in completing) addGhost(completingTile(newGhost.type), point)
            }
        }
    }

    private fun completingTile(type: BlockShapeType): SpriteNode {
        val light = SpriteNode(textures.highlight)
        light.alpha = 0.1f
        light.run(Action.repeatForever(Action.sequence(Action.fadeTo(0.4f, 0.22f), Action.fadeTo(0.1f, 0.22f))))
        val sprite = SpriteNode(textures.tile(type))
        sprite.addChild(light)
        sprite.run(Action.repeatForever(Action.sequence(Action.scaleTo(1.05f, 0.22f), Action.scaleTo(0.97f, 0.22f))))
        return sprite
    }

    private fun addGhost(sprite: SpriteNode, point: GridPoint) {
        sprite.moveTo(metrics.cellX(point.col), metrics.cellY(point.row))
        sprite.z = 3f
        content.addChild(sprite)
        ghostSprites += sprite
    }

    private companion object {
        const val BOUNCE = "bounce"
    }
}

/** Tepsideki parça. Sürükleme sırasında yalnızca konumu ve ölçeği değişir. */
class PieceNode(val slot: Int, val type: BlockShapeType, private val metrics: SceneMetrics, textures: TileTextures) : Node() {
    val shape = type.shape
    private val trayScale = metrics.trayScale(shape)

    init {
        for (cell in shape.cells) {
            val sprite = SpriteNode(textures.tile(type))
            sprite.moveTo(
                (cell.col - (shape.colSpan - 1) / 2f) * metrics.cell,
                ((shape.rowSpan - 1) / 2f - cell.row) * metrics.cell,
            )
            addChild(sprite)
        }
        moveTo(metrics.slotCenterX(slot), metrics.slotCenterY)
        z = SceneLayer.TRAY
        setScale(trayScale)
    }

    /** Sol üst hücrenin merkezi; yerleştirme hesabı buradan yapılır. */
    val originX: Float get() = x - (shape.colSpan - 1) / 2f * metrics.cell
    val originY: Float get() = y + (shape.rowSpan - 1) / 2f * metrics.cell

    fun appear(delay: Float) {
        alpha = 0f
        setScale(trayScale * 0.7f)
        run(
            Action.sequence(Action.wait(delay), Action.group(Action.fadeIn(0.16f), Action.scaleTo(trayScale, 0.22f, Easing.OUT))),
            MOTION,
        )
    }

    fun beginDrag() {
        // Geri dönüş animasyonu sürüyorsa durdurulur; yoksa parça parmakla çekişir.
        alpha = 1f
        z = SceneLayer.DRAG
        run(Action.scaleTo(1.04f, 0.08f), MOTION)
    }

    fun returnHome() {
        z = SceneLayer.TRAY
        run(
            Action.group(
                Action.moveTo(metrics.slotCenterX(slot), metrics.slotCenterY, 0.18f, Easing.OUT), Action.scaleTo(trayScale, 0.18f),
            ),
            MOTION,
        )
    }

    private companion object {
        const val MOTION = "motion"
    }
}
