// Küçük bir sahne ağacı. iOS'taki SpriteKit kodunun buraya satır satır taşınabilmesi için onun kurallarını izler:
// y yukarı doğru artar, açılar radyandır ve saat yönünün tersinedir, boylar dp'dir.

package com.eminalan.blocknova.engine

import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.Path
import android.graphics.PorterDuff
import android.graphics.PorterDuffColorFilter
import android.graphics.PorterDuffXfermode
import android.graphics.RectF
import kotlin.math.PI
import kotlin.math.roundToInt

open class Node {
    var x = 0f
    var y = 0f
    var scaleX = 1f
    var scaleY = 1f
    var rotation = 0f
    var alpha = 1f
    var isHidden = false

    /** Kardeşler arasındaki çizim sırası; eksi olanlar ebeveynin altında kalır. */
    var z = 0f
        set(value) {
            field = value
            parent?.needsSort = true
        }

    var parent: Node? = null
        private set
    private val children = ArrayList<Node>()
    private var needsSort = false

    private class RunningAction(val key: String?, val action: Action.Running)

    private val actions = ArrayList<RunningAction>()

    fun setScale(scale: Float) {
        scaleX = scale
        scaleY = scale
    }

    fun moveTo(x: Float, y: Float) {
        this.x = x
        this.y = y
    }

    fun addChild(node: Node) {
        node.removeFromParent()
        node.parent = this
        children += node
        needsSort = true
    }

    fun removeFromParent() {
        parent?.children?.remove(this)
        parent = null
    }

    fun removeAllChildren() {
        for (child in children) child.parent = null
        children.clear()
    }

    /** Aynı anahtarla başlatılan eylem öncekinin yerine geçer. */
    fun run(action: Action, key: String? = null) {
        if (key != null) removeAction(key)
        actions += RunningAction(key, action.start())
    }

    fun removeAction(key: String) {
        actions.removeAll { it.key == key }
    }

    fun removeAllActions() = actions.clear()

    fun update(dt: Float) {
        // Eylem ve çocuklar sırasında listeler değişebilir; bu yüzden kopya üstünde yürünür.
        if (actions.isNotEmpty()) {
            for (running in actions.toTypedArray()) {
                if (running in actions && running.action.step(this, dt) >= 0) actions.remove(running)
            }
        }
        if (children.isNotEmpty()) for (child in children.toTypedArray()) child.update(dt)
    }

    fun draw(canvas: Canvas, parentAlpha: Float = 1f) {
        val opacity = alpha * parentAlpha
        if (isHidden || opacity <= 0.002f) return
        if (needsSort) {
            children.sortBy { it.z }
            needsSort = false
        }
        canvas.save()
        canvas.translate(x, y)
        if (rotation != 0f) canvas.rotate(rotation * 180f / PI.toFloat())
        if (scaleX != 1f || scaleY != 1f) canvas.scale(scaleX, scaleY)
        var index = 0
        while (index < children.size && children[index].z < 0) children[index++].draw(canvas, opacity)
        drawSelf(canvas, opacity)
        while (index < children.size) children[index++].draw(canvas, opacity)
        canvas.restore()
    }

    protected open fun drawSelf(canvas: Canvas, opacity: Float) = Unit
}

/** Tek dokulu düğüm. Dokusu yoksa düz renkli dikdörtgendir. */
class SpriteNode(var texture: Texture?, width: Float, height: Float) : Node() {
    constructor(texture: Texture) : this(texture, texture.width, texture.height)
    constructor(color: Int, width: Float, height: Float) : this(null, width, height) {
        this.color = color
    }

    var width = width
    var height = height

    /** Düğümün konumuna gelen ve çevresinde döndüğü nokta; (0, 0) sol alt köşedir. */
    var anchorX = 0.5f
    var anchorY = 0.5f

    /** Işık gibi toplanarak çizilir. */
    var isAdditive = false

    /** Beyaz dokuyu bu renge boyar. */
    var color: Int? = null
        set(value) {
            field = value
            tint = value?.let { PorterDuffColorFilter(it, PorterDuff.Mode.MULTIPLY) }
        }
    private var tint: PorterDuffColorFilter? = null

    override fun drawSelf(canvas: Canvas, opacity: Float) {
        val bitmap = texture?.bitmap
        paint.xfermode = if (isAdditive) additive else null
        if (bitmap == null) {
            paint.colorFilter = null
            paint.color = color ?: return
            paint.alpha = (opacity * 255).roundToInt().coerceIn(0, 255)
            area.set(-width * anchorX, -height * anchorY, width * (1 - anchorX), height * (1 - anchorY))
            canvas.drawRect(area, paint)
        } else {
            paint.colorFilter = tint
            paint.alpha = (opacity * 255).roundToInt().coerceIn(0, 255)
            // Sahne y yukarı çizilir, bit eşlem y aşağıdır.
            area.set(-width * anchorX, -height * (1 - anchorY), width * (1 - anchorX), height * anchorY)
            canvas.scale(1f, -1f)
            canvas.drawBitmap(bitmap, null, area, paint)
            canvas.scale(1f, -1f)
        }
    }

    private companion object {
        // Çizim yalnızca ana iş parçacığında yapılır.
        val paint by lazy { Paint(Paint.ANTI_ALIAS_FLAG or Paint.FILTER_BITMAP_FLAG or Paint.DITHER_FLAG) }
        val area by lazy { RectF() }
        val additive by lazy { PorterDuffXfermode(PorterDuff.Mode.ADD) }
    }
}

/** Çocuklarını `path` ile kırpar; yol da y yukarı çizilir. Kırpılacak çocukların `z` değeri eksi olmamalıdır. */
class CropNode(private val path: Path) : Node() {
    override fun drawSelf(canvas: Canvas, opacity: Float) {
        canvas.clipPath(path)
    }
}
