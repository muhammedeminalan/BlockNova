// Oyunun görünümü. Tema yalnızca görseldir; kuralları, skoru ve kaydı etkilemez. iOS: UI/Theme/Theme.swift
//
// Yeni tema: ID'ye ekle, aşağıda tanımla. Derleyici çizim ve efekt dosyalarında eksik kalan yerleri gösterir.

package com.eminalan.blocknova.ui.theme

import android.graphics.Color
import android.graphics.Paint
import android.graphics.Typeface
import androidx.compose.runtime.staticCompositionLocalOf
import com.eminalan.blocknova.engine.hex
import com.eminalan.blocknova.game.BlockShapeType
import com.eminalan.blocknova.game.BlockShapeType.*

class Theme(
    val id: ID,
    /** Blok renkleri; `colorIndex` bu listeyi gösterir. */
    val palette: List<Int>,
    val ink: Int,
    val soft: Int,
    val accent: Int,
    /** Bilgi hapları ve ayar kartları. */
    val panel: Int,
    val background: List<Int>,
    val card: List<Int>,
    val cardBorder: Int,
    val cardRadius: Float,
    val buttonInk: Int,
    /** 2, 3 ve 4+ çizgi birden kırılınca çıkan yazılar. */
    private val comboWords: List<String>,
) {
    /** `key`, ses dosyalarının adının ilk yarısıdır: "nova-clear.wav". */
    enum class ID(val key: String) { NOVA("nova") }

    enum class TextWeight { DISPLAY, BODY }

    fun comboWord(lineCount: Int): String? =
        if (lineCount < 2) null else comboWords[minOf(lineCount - 2, comboWords.lastIndex)]

    fun color(type: BlockShapeType): Int = palette[colorIndex(type)]

    fun typeface(weight: TextWeight): Typeface = when (id) {
        ID.NOVA -> Typeface.create(if (weight == TextWeight.DISPLAY) "sans-serif-black" else "sans-serif-medium", Typeface.NORMAL)
    }

    /** Harflerin enine genişletilmesi; Android'de geniş sistem yazı tipi yoktur. */
    val textStretch: Float
        get() = when (id) {
            ID.NOVA -> 1.2f
        }

    fun textPaint(size: Float): Paint = Paint(Paint.ANTI_ALIAS_FLAG).also {
        it.typeface = typeface(TextWeight.DISPLAY)
        it.textSize = size
        it.textScaleX = textStretch
    }

    companion object {
        val nova = Theme(
            id = ID.NOVA,
            palette = listOf(0xFF5A5F, 0xFF9A3D, 0xFFE45C, 0x54F0A4, 0x45C4FF, 0x8D7BFF, 0xFF6BD6).map { hex(it) },
            ink = hex(0xFFF4E6), soft = hex(0xB9A3D6), accent = hex(0xFFB347),
            panel = hex(0xFFFFFF, 0.11f),
            background = listOf(0x12072B, 0x2B0F4F, 0x160A33).map { hex(it) },
            card = listOf(0x371463, 0x180A38).map { hex(it) },
            cardBorder = hex(0xFFB347), cardRadius = 36f, buttonInk = hex(0x2B0A24),
            comboWords = listOf("ÇİFT!", "ÜÇLÜ!", "NOVA!"),
        )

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

val LocalTheme = staticCompositionLocalOf { Theme.nova }
