// Aslan, Kartal, Kanarya ve Fırtına temaları. iOS: UI/Theme/Theme+Fan.swift
//
// Çizimler özgündür. Kulüp adı, arması, sloganı ya da marşı eklenmez; bunlar tescilli marka ve telifli eserdir.

package com.eminalan.blocknova.ui.theme

import com.eminalan.blocknova.engine.hex

private fun pair(vararg colors: Int?): List<Int?> = colors.map { color -> color?.let { hex(it) } }

val aslan = Theme(
    id = Theme.ID.ASLAN, name = "Aslan", tagline = "Meşaleli gece, pençe izleri", isLight = false,
    palette = hexes(0xD8142F, 0xFDB913, 0xF0263F, 0xFF8A1C, 0xFFF0CF, 0xFDB913, 0xFFD862),
    secondColors = pair(0xFDB913, null, null, null, null, 0xD8142F, null),
    ink = hex(0xFFF3D6), soft = hex(0xF0B59A), accent = hex(0xFDB913),
    panel = hex(0xFFFFFF, 0.12f),
    background = hexes(0x4A0614, 0x8A0B25, 0x2B030B),
    ground = hexes(0x1C0C10, 0x170A0D), veil = hex(0x140005, 0.72f),
    card = hexes(0x8A0C24, 0x3D0410),
    cardBorder = hex(0xFDB913), cardRadius = 18f, buttonInk = hex(0x7A0A1E),
    comboWords = listOf("PENÇE!", "KÜKRE!", "ASLAN GİBİ!"),
)

val kartal = Theme(
    id = Theme.ID.KARTAL, name = "Kartal", tagline = "Karlı zirve, uçuşan tüyler", isLight = true,
    palette = hexes(0x17171A, 0xFFFFFF, 0x2B2C33, 0x17171A, 0xF2B01E, 0xD5122C, 0xFFFFFF),
    secondColors = pair(null, null, null, 0xFFFFFF, null, null, 0x17171A),
    ink = hex(0x111114), soft = hex(0x5D5F69), accent = hex(0xD5122C),
    panel = hex(0xFFFFFF, 0.85f),
    background = hexes(0xFBFBFD, 0xE4E5EA, 0xC6C8D0),
    ground = hexes(0x8D92A0, 0x959AA8), veil = hex(0x0E0E12, 0.55f),
    card = hexes(0xFFFFFF, 0xECECF0),
    cardBorder = hex(0x17171A), cardRadius = 8f, buttonInk = hex(0xFFFFFF),
    comboWords = listOf("SÜZÜL!", "KANAT!", "YÜKSEK UÇ!"),
)

val kanarya = Theme(
    id = Theme.ID.KANARYA, name = "Kanarya", tagline = "Güneşli gün, neşeli kuşlar", isLight = true,
    palette = hexes(0xFFE100, 0x4C8DFF, 0xFFFFFF, 0xFFE100, 0xFF9A1F, 0x9AD5FF, 0xFFE100),
    secondColors = pair(null, null, null, 0x1746B8, null, null, 0x1746B8),
    ink = hex(0x0A1F4D), soft = hex(0x3F5689), accent = hex(0x12389C),
    panel = hex(0xFFFFFF, 0.72f),
    background = hexes(0xFFF04A, 0xFFDF1A, 0xFFC21A),
    ground = hexes(0x0D2765, 0x0B2158), veil = hex(0x081846, 0.55f),
    card = hexes(0xFFFFFF, 0xFFF4B0),
    cardBorder = hex(0x12389C), cardRadius = 34f, buttonInk = hex(0xFFE100),
    comboWords = listOf("CİK CİK!", "ŞAKI!", "BAYRAM!"),
)

val firtina = Theme(
    id = Theme.ID.FIRTINA, name = "Fırtına", tagline = "Dalgalar, şimşek ve hamsiler", isLight = false,
    palette = hexes(0xC4285A, 0x3FB4E8, 0xE0567E, 0x2F86DC, 0xEAF6FC, 0xF08CA8, 0x74D3F2),
    secondColors = pair(0x4FC1F0, 0x9C1B3F, 0x8A1637, 0x8FE0FA, 0x3FB4E8, 0xC93A62, 0x1F6FB5),
    ink = hex(0xEEF8FF), soft = hex(0xA9C8DD), accent = hex(0x6FD0F7),
    panel = hex(0xFFFFFF, 0.14f),
    background = hexes(0x4B0D26, 0x3A1F45, 0x1D4A73, 0x0C3557),
    ground = hexes(0x111A2E, 0x0E2338), veil = hex(0x040C1A, 0.7f),
    card = hexes(0x6D1231, 0x12304F),
    cardBorder = hex(0x6FD0F7), cardRadius = 22f, buttonInk = hex(0xFFFFFF),
    comboWords = listOf("DALGA!", "ŞİMŞEK!", "FIRTINA!"),
)
