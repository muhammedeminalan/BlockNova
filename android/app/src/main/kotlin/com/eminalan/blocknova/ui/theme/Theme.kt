// Oyunun görünümü. Tema yalnızca görseldir; kuralları, skoru ve kaydı etkilemez. iOS: UI/Theme/Theme.swift
//
// Yeni tema: ID'ye ekle, aşağıda ya da FanThemes.kt içinde tanımla. Derleyici çizim ve efekt dosyalarında eksik kalan yerleri gösterir.

package com.eminalan.blocknova.ui.theme

import android.graphics.Color
import android.graphics.Paint
import android.graphics.Typeface
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.staticCompositionLocalOf
import androidx.compose.ui.unit.dp
import com.eminalan.blocknova.engine.hex
import com.eminalan.blocknova.game.BlockShapeType
import com.eminalan.blocknova.game.BlockShapeType.*

class Theme(
    val id: ID,
    val name: String,
    val tagline: String,
    val isLight: Boolean,
    /** Blok renkleri; `colorIndex` bu listeyi gösterir. */
    val palette: List<Int>,
    /** İki renkli blokların ikinci renkleri. */
    private val secondColors: List<Int?> = emptyList(),
    val ink: Int,
    val soft: Int,
    val accent: Int,
    /** Bilgi hapları ve ayar kartları. */
    val panel: Int,
    val background: List<Int>,
    /** Boş hücrelerin ve tepsinin iki tonu. Blok renklerinden belirgin biçimde uzak olmalıdır; ThemeTest ölçer. */
    val ground: List<Int> = emptyList(),
    /** Oyun bitince ekranı örten perde. */
    val veil: Int,
    val card: List<Int>,
    val cardBorder: Int,
    val cardRadius: Float,
    val buttonInk: Int,
    /** 2, 3 ve 4+ çizgi birden kırılınca çıkan yazılar. */
    private val comboWords: List<String>,
) {
    /** `key` hem ayarlara yazılır hem de ses dosyalarının adının ilk yarısıdır ("nova-clear.wav"); değiştirilmez. */
    enum class ID(val key: String) {
        NOVA("nova"), JOLE("jole"), KRISTAL("kristal"),
        ASLAN("aslan"), KARTAL("kartal"), KANARYA("kanarya"), FIRTINA("firtina"),
    }

    enum class TextWeight { DISPLAY, BODY }

    fun comboWord(lineCount: Int): String? =
        if (lineCount < 2) null else comboWords[minOf(lineCount - 2, comboWords.lastIndex)]

    fun color(type: BlockShapeType): Int = palette[colorIndex(type)]

    /** null ise blok tek renktir. */
    fun secondColor(index: Int): Int? = secondColors.getOrNull(index)

    /** Skor hapı ve yuvarlak düğmelerin zemini. */
    val panelShape: RoundedCornerShape
        get() = if (id == ID.KRISTAL || id == ID.KARTAL) RoundedCornerShape(8.dp) else RoundedCornerShape(percent = 50)

    /** Android'in kendi yazı tipleri; iOS'takilerin en yakınları seçildi. */
    fun typeface(weight: TextWeight): Typeface {
        val isDisplay = weight == TextWeight.DISPLAY
        return when (id) {
            ID.NOVA, ID.JOLE, ID.KANARYA, ID.FIRTINA ->
                Typeface.create(if (isDisplay) "sans-serif-black" else "sans-serif-medium", Typeface.NORMAL)
            ID.KRISTAL, ID.ASLAN -> Typeface.create("serif", Typeface.BOLD)
            ID.KARTAL -> Typeface.create("sans-serif-condensed", Typeface.BOLD)
        }
    }

    /** Harflerin enine genişletilmesi; Android'de geniş ve dar yazı tipi çeşidi azdır. */
    val textStretch: Float
        get() = when (id) {
            ID.NOVA -> 1.2f
            ID.ASLAN, ID.FIRTINA -> 1.12f
            ID.JOLE, ID.KRISTAL, ID.KANARYA -> 1f
            ID.KARTAL -> 0.9f
        }

    fun textPaint(size: Float): Paint = Paint(Paint.ANTI_ALIAS_FLAG).also {
        it.typeface = typeface(TextWeight.DISPLAY)
        it.textSize = size
        it.textScaleX = textStretch
    }

    companion object {
        val nova = Theme(
            id = ID.NOVA, name = "Nova", tagline = "Uzayda yanan yıldızlar", isLight = false,
            palette = hexes(0xFF5A5F, 0xFF9A3D, 0xFFE45C, 0x54F0A4, 0x45C4FF, 0x8D7BFF, 0xFF6BD6),
            ink = hex(0xFFF4E6), soft = hex(0xB9A3D6), accent = hex(0xFFB347),
            panel = hex(0xFFFFFF, 0.11f),
            background = hexes(0x12072B, 0x2B0F4F, 0x160A33),
            veil = hex(0x000000, 0.7f),
            card = hexes(0x371463, 0x180A38),
            cardBorder = hex(0xFFB347), cardRadius = 36f, buttonInk = hex(0x2B0A24),
            comboWords = listOf("ÇİFT!", "ÜÇLÜ!", "NOVA!"),
        )

        val jole = Theme(
            id = ID.JOLE, name = "Jöle", tagline = "Yumuşak ve neşeli", isLight = true,
            palette = hexes(0xFF5470, 0xFF9433, 0xFFCB2E, 0x4FCB5C, 0x2FB0F5, 0x8A66F0, 0xFF77C4),
            ink = hex(0x3B2A6B), soft = hex(0x6C5A9E), accent = hex(0xFF5470),
            panel = hex(0xFFFFFF, 0.79f),
            background = hexes(0x7FD6FF, 0xC9EFFF, 0xFFF0CF),
            veil = hex(0x5945AB, 0.5f),
            card = hexes(0xFFFFFF, 0xFFFFFF),
            cardBorder = hex(0xFFD6E6), cardRadius = 36f, buttonInk = hex(0xFFFFFF),
            comboWords = listOf("TATLI!", "ŞAHANE!", "ŞEKER YAĞMURU!"),
        )

        val kristal = Theme(
            id = ID.KRISTAL, name = "Kristal", tagline = "Kesme taş ve pirinç", isLight = false,
            palette = hexes(0xE8284A, 0xF0861C, 0xF6CF3C, 0x14AD6A, 0x2A6BE6, 0x9445DD, 0x35C9D4),
            ink = hex(0xFFE9BF), soft = hex(0xD9A58F), accent = hex(0xF3C969),
            panel = hex(0xFFFFFF, 0.11f),
            background = hexes(0x5C1230, 0x3E0A22, 0x280515),
            veil = hex(0x000000, 0.7f),
            card = hexes(0x6A1838, 0x3A0A20),
            cardBorder = hex(0xF3C969), cardRadius = 14f, buttonInk = hex(0x46091F),
            comboWords = listOf("PARLAK!", "GÖZ ALICI!", "HAZİNE!"),
        )

        /** Ayarlardaki sırayla. */
        val all: List<Theme> by lazy { ID.entries.map(::of) }

        fun of(id: ID): Theme = when (id) {
            ID.NOVA -> nova
            ID.JOLE -> jole
            ID.KRISTAL -> kristal
            ID.ASLAN -> aslan
            ID.KARTAL -> kartal
            ID.KANARYA -> kanarya
            ID.FIRTINA -> firtina
        }

        fun colorIndex(type: BlockShapeType): Int = when (type) {
            single, square3x3, lShape4, vertical5, tUp, bigCornerBottomRight -> 0
            horizontal2, rect3x2, square4x4, miniLUp, lFlat, tDown, diagonal3Up -> 1
            singleGold, horizontal3, rect2x3, rect4x3, jFlat, bigCornerTopLeft -> 2
            vertical2, vertical4, jShape4, sShape, sVertical, bigCornerTopRight, diagonal2Down -> 3
            horizontal4, horizontal5, vertical3, jShape, miniJ, lFlatDown, tLeft, bigCornerBottomLeft -> 4
            square2x2, rect3x4, lShapeUp, cornerShape, zShape, zVertical, jFlatDown, diagonal3Down -> 5
            lShape, miniL, lShapeUpLeft, tRight, diagonal2Up -> 6
        }
    }
}

const val WHITE = Color.WHITE

fun hexes(vararg colors: Int): List<Int> = colors.map { hex(it) }

val LocalTheme = staticCompositionLocalOf { Theme.nova }
