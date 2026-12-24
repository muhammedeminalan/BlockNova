// Temanın hareketli arka planı. Oyun sahnesi de menüler de aynı düğümü kullanır.
// iOS: UI/Theme/BackdropNode.swift, BackdropView.swift

package com.eminalan.blocknova.ui.theme

import android.animation.ValueAnimator
import android.graphics.Canvas
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Rect
import com.eminalan.blocknova.engine.Drawing
import com.eminalan.blocknova.engine.Node
import com.eminalan.blocknova.engine.Scene
import com.eminalan.blocknova.engine.SceneView
import com.eminalan.blocknova.engine.SpriteNode
import com.eminalan.blocknova.engine.dot
import com.eminalan.blocknova.engine.fill
import com.eminalan.blocknova.engine.hex
import com.eminalan.blocknova.engine.stroke
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.exp
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin
import kotlin.random.Random

/** Oyuncu telefon ayarlarından animasyonları kapattıysa sarsıntı ve parlama yapılmaz. */
val reducesMotion: Boolean get() = !ValueAnimator.areAnimatorsEnabled()

fun Random.between(from: Float, until: Float): Float = from + nextFloat() * (until - from)

/** `focusX`, `focusY`: ışığın toplandığı yer (oyunda skor ya da tahta). */
class BackdropNode(
    private val theme: Theme, private val width: Float, private val height: Float, private val focusX: Float, private val focusY: Float,
) : Node() {
    private var time = 0f
    private var pulse = 0f
    private var warp = 0f

    /** Geçen süreye göre hareketli parçaları ilerletir. */
    private val move: (dt: Float) -> Unit

    init {
        val base = SpriteNode(Drawing.texture(width, height, scale = 1.5f, ::drawBase))
        base.moveTo(width / 2, height / 2)
        addChild(base)
        move = when (theme.id) {
            Theme.ID.NOVA -> buildNova()
            Theme.ID.JOLE -> buildJole()
            Theme.ID.KRISTAL -> buildKristal()
            Theme.ID.ASLAN, Theme.ID.KARTAL, Theme.ID.KANARYA, Theme.ID.FIRTINA -> {
                val scenery = FanScenery(theme, width, height)
                addChild(scenery);
                { dt -> scenery.advance(time, dt, pulse) }
            }
        }
        advance(0f)
    }

    /** Çizgi kırılınca arka plan da tepki verir. */
    fun react(lineCount: Int) {
        pulse = min(1f, 0.35f * lineCount)
        if (!reducesMotion) warp = 0.35f + 0.25f * lineCount
    }

    fun advance(dt: Float) {
        time += dt
        pulse *= exp(-dt * 1.6f)
        warp *= exp(-dt * 2.5f)
        move(dt)
    }

    private fun buildNova(): (Float) -> Unit {
        class Star(val node: SpriteNode, val depth: Float, val phase: Float)

        val dot = Drawing.texture(4f, 4f) { it.fill(Drawing.oval(0.5f, 0.5f, 3f, 3f), WHITE) }
        val stars = List(110) {
            val depth = Random.between(0.3f, 1f)
            val node = SpriteNode(dot, 2.4f * depth, 2.4f * depth)
            node.moveTo(Random.between(0f, width), Random.between(0f, height))
            addChild(node)
            Star(node, depth, Random.between(0f, 2 * PI.toFloat()))
        }
        val radius = width * 0.42f
        val glow = addGlow(radius) {
            it.fill(Drawing.radial(listOf(hex(0xFFD9A0, 0.4f), hex(0xFF7A45, 0.2f), hex(0xFF5A5F, 0f)), radius, radius, radius))
        }
        return { dt ->
            for (star in stars) {
                val twinkle = sin(time * 2 + star.phase).let { it * it }
                star.node.alpha = (0.35f + 0.45f * twinkle) * star.depth
                star.node.scaleY = 1 + warp * 14 * star.depth
                star.node.y -= (7 + warp * 260) * star.depth * dt
                if (star.node.y < -20) star.node.y += height + 40
            }
            glow.setScale(1 + 0.05f * sin(time * 2) + pulse * 0.5f)
        }
    }

    private fun buildJole(): (Float) -> Unit {
        val puff = Drawing.texture(96f, 56f) {
            it.dot(24f, 32f, 22f, WHITE)
            it.dot(48f, 27f, 26f, WHITE)
            it.dot(73f, 33f, 21f, WHITE)
        }
        val clouds = List(4) { index ->
            val scale = if (index % 2 == 0) 0.8f else 1.2f
            val node = SpriteNode(puff, 96 * scale, 56 * scale)
            node.alpha = 0.72f
            node.moveTo(index * 137f % width, height * (0.92f - index * 0.062f))
            addChild(node)
            node
        }
        return { dt ->
            clouds.forEachIndexed { index, cloud ->
                cloud.x += (6 + index * 2) * dt
                if (cloud.x > width + cloud.width / 2) cloud.x = -cloud.width / 2
            }
        }
    }

    private fun buildKristal(): (Float) -> Unit {
        val radius = max(width, height) * 0.6f
        val rays = addGlow(radius) { drawRays(it, radius, count = 12, color = hex(0xFFE2A0)) }
        return {
            rays.alpha = pulse * 0.35f
            rays.rotation = -time * 0.4f
        }
    }

    private fun addGlow(radius: Float, draw: (Canvas) -> Unit): SpriteNode {
        val glow = SpriteNode(Drawing.texture(radius * 2, radius * 2, scale = 1f, draw))
        glow.moveTo(focusX, focusY)
        addChild(glow)
        return glow
    }

    // Sabit zemin

    private fun drawBase(canvas: Canvas) {
        val w = width
        val h = height
        canvas.fill(Drawing.linear(theme.background, 0f, 0f, 0f, h))
        fun blob(rgb: Int, alpha: Float, x: Float, y: Float, radius: Float) =
            canvas.fill(Drawing.radial(listOf(hex(rgb, alpha), hex(rgb, 0f)), x, y, radius))
        when (theme.id) {
            Theme.ID.NOVA -> {
                blob(0xB0306A, 0.33f, w * 0.15f, h * 0.76f, w * 0.82f)
                blob(0x2F6BD6, 0.27f, w * 0.92f, h * 0.36f, w * 0.72f)
            }
            Theme.ID.JOLE -> {
                fun hill(rgb: Int, x: Float, y: Float, width: Float) =
                    canvas.fill(Drawing.oval(x - width / 2, y, width, w * 0.77f), hex(rgb))
                hill(0xFFB3D1, w * 0.18f, h * 0.846f, w * 1.33f)
                hill(0xFFD08A, w * 0.87f, h * 0.865f, w * 1.28f)
            }
            Theme.ID.KRISTAL -> {
                blob(0xC4405A, 0.47f, w / 2, h * 0.13f, w * 0.85f)
                canvas.stroke(diamonds(w, h), hex(0xFFD9A0, 0.07f), 1f)
            }
            Theme.ID.ASLAN, Theme.ID.KARTAL, Theme.ID.KANARYA, Theme.ID.FIRTINA -> FanScenery.drawBase(canvas, theme, w, h)
        }
    }

    private fun diamonds(w: Float, h: Float) = Drawing.path {
        val step = 26f
        for (row in 0..((h + step * 2) / step).toInt()) {
            val y = (row - 1) * step
            var x = if (row % 2 == 0) 0f else step
            while (x <= w + step) {
                moveTo(x - step, y)
                lineTo(x, y - step)
                lineTo(x + step, y)
                x += step * 2
            }
        }
    }
}

/** Dokunun ortasından çevreye yayılan ışınlar. */
fun drawRays(canvas: Canvas, radius: Float, count: Int, color: Int) = repeat(count) { index ->
    val angle = index * 2 * PI.toFloat() / count
    val corners = listOf(-0.066f, 0.066f).map { radius + cos(angle + it) * radius to radius + sin(angle + it) * radius }
    canvas.fill(Drawing.polygon(listOf(radius to radius) + corners), color)
}

private class BackdropScene(private val theme: Theme, width: Float, height: Float) : Scene() {
    private val backdrop = BackdropNode(theme, width, height, focusX = width / 2, focusY = height * 0.85f)
    private var hero: HeroNode? = null

    init {
        this.height = height
        root.addChild(backdrop)
    }

    /** `area` dp'dir, y aşağı doğru artar. */
    fun placeHero(area: Rect) {
        val node = hero ?: HeroNode(theme).also {
            root.addChild(it)
            hero = it
        }
        node.moveTo(area.center.x, height - area.center.y)
        node.setScale(minOf(area.width / HeroNode.DESIGN_WIDTH, area.height / HeroNode.DESIGN_HEIGHT, 1.3f))
    }

    override fun advance(dt: Float) {
        super.advance(dt)
        backdrop.advance(dt)
        hero?.advance(dt)
    }
}

/** Menülerin arka planı. `hero` verilirse o alana ana ekran canlandırması konur. */
@Composable
fun BackdropView(theme: Theme, modifier: Modifier = Modifier, hero: Rect? = null) {
    BoxWithConstraints(modifier.fillMaxSize()) {
        val width = maxWidth.value
        val height = maxHeight.value
        val scene = remember(theme, width, height) { BackdropScene(theme, width, height) }
        remember(scene, hero) { if (hero != null && !hero.isEmpty) scene.placeHero(hero) }
        SceneView(scene, Modifier.fillMaxSize())
    }
}
