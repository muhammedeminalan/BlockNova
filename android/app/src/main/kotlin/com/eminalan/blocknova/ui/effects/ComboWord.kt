// "NOVA!", "TATLI!", "HAZİNE!" gibi büyük yazılar. Her tema farklı çizer ve farklı sahneye çıkarır.
// iOS: UI/Effects/ComboWord.swift

package com.eminalan.blocknova.ui.effects

import com.eminalan.blocknova.engine.Action
import com.eminalan.blocknova.engine.CropNode
import com.eminalan.blocknova.engine.Drawing
import com.eminalan.blocknova.engine.Easing
import com.eminalan.blocknova.engine.Node
import com.eminalan.blocknova.engine.SpriteNode
import com.eminalan.blocknova.engine.fill
import com.eminalan.blocknova.engine.hex
import com.eminalan.blocknova.engine.rect
import com.eminalan.blocknova.engine.withAlpha
import com.eminalan.blocknova.ui.theme.MascotArt
import com.eminalan.blocknova.ui.theme.TextArt
import com.eminalan.blocknova.ui.theme.TextArt.Style
import com.eminalan.blocknova.ui.theme.Theme
import com.eminalan.blocknova.ui.theme.WHITE
import com.eminalan.blocknova.ui.theme.hexes
import kotlin.math.sin

class ComboWord private constructor(private val text: String, private val theme: Theme, private val size: Float) {
    private fun make(): Node {
        val word = when (theme.id) {
            Theme.ID.NOVA -> nova()
            Theme.ID.JOLE -> jole()
            Theme.ID.KRISTAL -> kristal()
            Theme.ID.ASLAN -> aslan()
            Theme.ID.KARTAL -> kartal()
            Theme.ID.KANARYA -> kanarya()
            Theme.ID.FIRTINA -> firtina()
        }
        word.run(Action.sequence(Action.wait(DURATION - 0.25f), Action.fadeOut(0.25f), Action.removeFromParent()))
        return word
    }

    private fun sprite(style: Style) = SpriteNode(TextArt.texture(text, theme, size, style))

    /** Hafifçe hedefi aşıp geri oturur. */
    private fun popIn(duration: Float) =
        Action.sequence(Action.scaleTo(1.12f, duration * 0.65f, Easing.OUT), Action.scaleTo(1f, duration * 0.35f, Easing.IN_OUT))

    private fun nova(): Node {
        val word = sprite(Style(listOf(WHITE, hex(0xFFE08A), hex(0xFF8A4A)), glow = hex(0xFF7A45)))
        word.setScale(0.01f)
        word.run(Action.sequence(popIn(0.34f), Action.scaleTo(1.09f, 1f)))
        return word
    }

    /** Harfler sırayla zıplar. */
    private fun jole(): Node {
        val colors = listOf(0, 1, 3, 4, 5).map { theme.palette[it] }
        return letters(
            style = { Style(listOf(colors[it % colors.size]), outline = WHITE, outlineWidth = size * 0.3f) },
            move = { sprite, index -> hopIn(sprite, index, height = size * 0.14f) },
        )
    }

    private fun kanarya(): Node {
        val style = Style(
            hexes(0xFFE100), outline = MascotArt.navy, outlineWidth = size * 0.22f, rim = WHITE, rimWidth = size * 0.42f,
        )
        return letters(style = { style }, move = { sprite, index -> hopIn(sprite, index, height = size * 0.18f) })
    }

    /** Harfler suyun üstündeymiş gibi dalgalanır. */
    private fun firtina(): Node {
        val style = Style(hexes(0xFFFFFF, 0xA5E3FB, 0x3FB4E8), outline = hex(0x5C0C26), outlineWidth = size * 0.28f)
        return letters(
            style = { style },
            move = { sprite, index ->
                sprite.setScale(0.01f)
                sprite.run(popIn(0.3f))
                sprite.run(Action.custom(DURATION) { node, elapsed -> node.y = sin(elapsed * 6 - index * 0.75f) * size * 0.13f })
            },
        )
    }

    private fun letters(style: (Int) -> Style, move: (SpriteNode, Int) -> Unit): Node {
        val word = Node()
        var x = -TextArt.width(text, theme, size) / 2
        text.forEachIndexed { index, character ->
            val letter = character.toString()
            val width = TextArt.width(letter, theme, size)
            if (character != ' ') {
                // Katmanlar ayrıdır: hiçbir harfin konturu komşu harfin üstüne binmez.
                val layers = style(index).layers.map { SpriteNode(TextArt.texture(letter, theme, size, it)) }
                layers.forEachIndexed { layer, sprite ->
                    sprite.moveTo(x + width / 2, 0f)
                    sprite.z = layer.toFloat()
                    move(sprite, index)
                    word.addChild(sprite)
                }
            }
            x += width
        }
        return word
    }

    private fun hopIn(sprite: SpriteNode, index: Int, height: Float) {
        sprite.setScale(0.01f)
        val hop = Action.sequence(Action.moveBy(0f, height, 0.22f, Easing.IN_OUT), Action.moveBy(0f, -height, 0.22f, Easing.IN_OUT))
        sprite.run(Action.sequence(Action.wait(index * 0.034f), popIn(0.3f), Action.repeatForever(hop)))
    }

    /** Yukarıdan hızla çarpar. */
    private fun aslan(): Node {
        val word = sprite(Style(hexes(0xFFF6D8, 0xFDB913, 0xFF7A1C), outline = hex(0x5E0014), outlineWidth = size * 0.26f))
        word.rotation = 0.06f
        word.setScale(2.1f)
        word.run(Action.sequence(Action.scaleTo(1f, 0.24f, Easing.OUT), Action.scaleTo(1.08f, 1.1f)))
        return word
    }

    /** Eğik siyah şerit soldan açılır. */
    private fun kartal(): Node {
        val width = TextArt.width(text, theme, size) + size * 0.9f
        val height = size * 1.3f
        val ribbon = SpriteNode(Drawing.texture(width + size * 0.6f, height) { canvas ->
            // Şerit sağa yatıktır.
            canvas.translate(size * 0.3f + height * 0.08f, 0f)
            canvas.skew(-0.16f, 0f)
            canvas.rect(0f, 0f, width, size * 1.16f, MascotArt.ink)
            canvas.rect(0f, size * 1.16f, width, size * 0.13f, theme.accent)
        })
        val label = sprite(Style(listOf(WHITE)))
        label.y = size * 0.05f
        ribbon.addChild(label)
        ribbon.x = -size * 3.5f
        ribbon.scaleX = 0.01f
        ribbon.run(Action.group(Action.moveToX(0f, 0.26f, Easing.OUT), Action.scaleTo(1f, 1f, 0.26f, Easing.OUT)))
        // Kayan şerit, sahnenin verdiği konumu bozmasın.
        return Node().also { it.addChild(ribbon) }
    }

    /** Altın yazının üstünden ışık kayar. */
    private fun kristal(): Node {
        val gold = sprite(Style(hexes(0xFFE3A0, 0xF0BD55, 0xC98A2E), outline = hex(0x2C0514), outlineWidth = size * 0.21f))
        val shine = SpriteNode(Drawing.texture(80f, 8f, scale = 1f) {
            it.fill(Drawing.linear(listOf(WHITE.withAlpha(0f), WHITE, WHITE.withAlpha(0f)), 0f, 0f, 80f, 0f))
        })
        shine.width = size * 2
        shine.height = size * 2
        shine.rotation = -0.3f
        val reach = gold.width / 2 + size * 1.5f
        shine.x = -reach
        shine.run(Action.sequence(Action.wait(0.2f), Action.moveToX(reach, 0.7f)))
        val crop = CropNode(TextArt.outline(text, theme, size))
        crop.addChild(shine)
        gold.addChild(crop)

        gold.alpha = 0f
        gold.setScale(1.5f)
        gold.run(Action.group(Action.scaleTo(1f, 0.27f, Easing.OUT), Action.fadeIn(0.16f)))
        return gold
    }

    companion object {
        const val DURATION = 1.35f

        fun make(text: String, theme: Theme, size: Float, maxWidth: Float): Node =
            ComboWord(text, theme, TextArt.fittedSize(text, theme, size, maxWidth)).make()

        /** Puan ve "YENİ REKOR!" yazılarının görünümü. */
        fun plainStyle(theme: Theme, size: Float): Style = when (theme.id) {
            Theme.ID.NOVA -> Style(listOf(WHITE), glow = theme.accent)
            Theme.ID.JOLE, Theme.ID.KANARYA -> Style(listOf(theme.accent), outline = WHITE, outlineWidth = size * 0.28f)
            Theme.ID.KRISTAL -> Style(listOf(theme.ink), outline = hex(0x2C0514), outlineWidth = size * 0.2f)
            Theme.ID.ASLAN -> Style(listOf(theme.accent), outline = hex(0x5E0014), outlineWidth = size * 0.26f)
            Theme.ID.KARTAL -> Style(listOf(theme.ink), outline = WHITE, outlineWidth = size * 0.26f)
            Theme.ID.FIRTINA -> Style(listOf(theme.ink), outline = hex(0x5C0C26), outlineWidth = size * 0.26f)
        }
    }
}
