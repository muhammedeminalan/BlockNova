// Temanın hareketli arka planı ve ana ekranın ortasındaki canlandırma.
// iOS: UI/Theme/BackdropNode.swift, HeroNode.swift, BackdropView.swift

package com.eminalan.blocknova.ui.theme

import android.animation.ValueAnimator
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
import com.eminalan.blocknova.engine.fill
import com.eminalan.blocknova.engine.hex
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.exp
import kotlin.math.min
import kotlin.math.sin
import kotlin.random.Random

/** Oyuncu telefon ayarlarından animasyonları kapattıysa sarsıntı ve parlama yapılmaz. */
val reducesMotion: Boolean get() = !ValueAnimator.areAnimatorsEnabled()

fun Random.between(from: Float, until: Float): Float = from + nextFloat() * (until - from)

/** `focusX`, `focusY`: ışığın toplandığı yer (oyunda skor). */
class BackdropNode(private val theme: Theme, width: Float, private val height: Float, focusX: Float, focusY: Float) : Node() {
    private var time = 0f
    private var pulse = 0f
    private var warp = 0f

    private class Star(val node: SpriteNode, val depth: Float, val phase: Float)

    private val stars = mutableListOf<Star>()
    private val glow: SpriteNode

    init {
        val base = SpriteNode(Drawing.texture(width, height, scale = 1.5f) { canvas ->
            canvas.fill(Drawing.linear(theme.background, 0f, 0f, 0f, height))
            fun blob(rgb: Int, alpha: Float, x: Float, y: Float, radius: Float) =
                canvas.fill(Drawing.radial(listOf(hex(rgb, alpha), hex(rgb, 0f)), x, y, radius))
            when (theme.id) {
                Theme.ID.NOVA -> {
                    blob(0xB0306A, 0.33f, width * 0.15f, height * 0.76f, width * 0.82f)
                    blob(0x2F6BD6, 0.27f, width * 0.92f, height * 0.36f, width * 0.72f)
                }
            }
        })
        base.moveTo(width / 2, height / 2)
        addChild(base)

        val dot = Drawing.texture(4f, 4f) { it.fill(Drawing.oval(0.5f, 0.5f, 3f, 3f), WHITE) }
        repeat(110) {
            val depth = Random.between(0.3f, 1f)
            val node = SpriteNode(dot, 2.4f * depth, 2.4f * depth)
            node.moveTo(Random.between(0f, width), Random.between(0f, height))
            node.z = 1f
            addChild(node)
            stars += Star(node, depth, Random.between(0f, 2 * PI.toFloat()))
        }

        val radius = width * 0.42f
        glow = SpriteNode(Drawing.texture(radius * 2, radius * 2, scale = 1f) {
            it.fill(Drawing.radial(listOf(hex(0xFFD9A0, 0.4f), hex(0xFF7A45, 0.2f), hex(0xFF5A5F, 0f)), radius, radius, radius))
        })
        glow.moveTo(focusX, focusY)
        glow.z = 1f
        addChild(glow)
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

/** Nova: yanan yıldız ve yörüngesindeki bloklar. */
class HeroNode(theme: Theme) : Node() {
    private var time = 0f
    private val glow = SpriteNode(Drawing.texture(340f, 340f, scale = 1f) {
        it.fill(Drawing.radial(listOf(hex(0xFFF3D6), hex(0xFF8A4A, 0.5f), hex(0xFF4F86, 0f)), 170f, 170f, 170f))
    })
    private val star = SpriteNode(Drawing.texture(140f, 140f) { it.fill(Drawing.star(70f, 70f, 69f), hex(0xFFFAF0)) })
    private val blocks = List(9) { SpriteNode(TileArt.texture(theme, it % theme.palette.size, 40f + it % 3 * 8)) }

    init {
        addChild(glow)
        addChild(star)
        blocks.forEach(::addChild)
        advance(0f)
    }

    fun advance(dt: Float) {
        time += dt
        glow.setScale(1 + 0.05f * sin(time * 2))
        star.setScale(0.94f + 0.07f * sin(time * 3))
        blocks.forEachIndexed { index, block ->
            val angle = time * 0.35f + index * 2 * PI.toFloat() / blocks.size
            val radius = 126f + index % 3 * 12
            block.moveTo(cos(angle) * radius, sin(angle) * radius * 0.85f)
            block.rotation = angle
        }
    }

    companion object {
        /** Çizimin tasarlandığı alan; ekrana göre ölçeklenir. */
        const val DESIGN_WIDTH = 370f
        const val DESIGN_HEIGHT = 320f
    }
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
