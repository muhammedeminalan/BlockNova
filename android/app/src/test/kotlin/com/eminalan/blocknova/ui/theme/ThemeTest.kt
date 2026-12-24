package com.eminalan.blocknova.ui.theme

import com.eminalan.blocknova.game.BlockShapeType
import com.eminalan.blocknova.game.KeyValueStore
import com.eminalan.blocknova.services.SettingsManager
import com.eminalan.blocknova.services.SoundEffect
import java.io.File
import kotlin.math.cbrt
import kotlin.math.pow
import kotlin.math.sqrt
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNull
import kotlin.test.assertTrue

class ThemeTest {
    private val store = object : KeyValueStore {
        val values = mutableMapOf<String, String?>()
        override fun read(key: String) = values[key]
        override fun write(key: String, value: String?) = values.set(key, value)
    }

    @Test
    fun novaIsTheDefault() = assertEquals(Theme.nova, SettingsManager(store).theme)

    @Test
    fun choiceSurvivesRelaunch() {
        assertEquals(7, Theme.all.size)
        for (theme in Theme.all) {
            SettingsManager(store).theme = theme
            assertEquals(theme, SettingsManager(store).theme)
        }
    }

    @Test
    fun unknownThemeFallsBackToNova() {
        store.write("theme", "kaldirilmis-tema")
        assertEquals(Theme.nova, SettingsManager(store).theme)
    }

    /** Eksik renk, oyun sırasında uygulamanın çökmesi demektir. */
    @Test
    fun everyShapeHasAColor() {
        for (theme in Theme.all) for (type in BlockShapeType.entries) {
            assertTrue(Theme.colorIndex(type) in theme.palette.indices, "${theme.id} $type")
        }
    }

    /** Blok, boş hücreden ve tepsiden kolayca ayrılmalı. İki renkli blokta renklerden birinin ayrılması yeter. */
    @Test
    fun tilesStandOutFromTheGround() {
        for (theme in listOf(Theme.of(Theme.ID.ASLAN), Theme.of(Theme.ID.KARTAL), Theme.of(Theme.ID.KANARYA), Theme.of(Theme.ID.FIRTINA))) {
            assertTrue(theme.ground.isNotEmpty(), "${theme.id}")
            for (index in theme.palette.indices) {
                val colors = listOfNotNull(theme.palette[index], theme.secondColor(index))
                val distance = colors.maxOf { color -> theme.ground.minOf { labDistance(color, it) } }
                assertTrue(distance > 35, "${theme.id} $index: $distance")
            }
        }
    }

    /** Eksik dosya sessizce geçer; oyunda fark edilmesi zordur. */
    @Test
    fun everySoundIsBundled() {
        val folder = File("../../BlockNova/Resources/Sounds")
        for (theme in Theme.all) for (name in SoundEffect.entries.map { it.key } + "music") {
            assertTrue(File(folder, "${theme.id.key}-$name.wav").isFile, "${theme.id.key}-$name")
        }
    }

    @Test
    fun comboWordsStartAtTwoLines() {
        for (theme in Theme.all) {
            assertNull(theme.comboWord(1))
            assertEquals(3, (2..4).map(theme::comboWord).toSet().size)
            assertEquals(theme.comboWord(4), theme.comboWord(9))
        }
    }

    /** CIE76: gözün gördüğü renk farkı. 0 aynı renk; 10'un altı yan yana zor ayrılır. */
    private fun labDistance(a: Int, b: Int): Double = sqrt(lab(a).zip(lab(b)) { x, y -> (x - y).pow(2) }.sum())

    private fun lab(color: Int): List<Double> {
        val (r, g, b) = listOf(16, 8, 0).map { shift ->
            val channel = (color shr shift and 0xFF) / 255.0
            if (channel <= 0.04045) channel / 12.92 else ((channel + 0.055) / 1.055).pow(2.4)
        }
        val (x, y, z) = listOf(
            (0.4124 * r + 0.3576 * g + 0.1805 * b) / 0.9505,
            0.2126 * r + 0.7152 * g + 0.0722 * b,
            (0.0193 * r + 0.1192 * g + 0.9505 * b) / 1.089,
        ).map { if (it > 0.008856) cbrt(it) else 7.787 * it + 16.0 / 116 }
        return listOf(116 * y - 16, 500 * (x - y), 200 * (y - z))
    }
}
