// Oyundaki blok şekilleri. Saf veri: renk ve çizim bilgisi içermez. iOS: Game/Models/BlockShape.swift

package com.eminalan.blocknova.game

/**
 * Adlar kayıt dosyasına yazılır; değiştirmek eski kayıtları bozar.
 * Adlar iOS ile aynıdır, bu yüzden küçük harfle başlar. "X" dolu hücredir.
 */
@Suppress("EnumEntryName")
enum class BlockShapeType(vararg pattern: String) {
    single("X"),
    singleGold("X"),
    horizontal2("XX"),
    horizontal3("XXX"),
    horizontal4("XXXX"),
    horizontal5("XXXXX"),
    vertical2("X", "X"),
    vertical3("X", "X", "X"),
    vertical4("X", "X", "X", "X"),
    vertical5("X", "X", "X", "X", "X"),
    square2x2("XX", "XX"),
    rect2x3("XXX", "XXX"),
    rect3x2("XX", "XX", "XX"),
    square3x3("XXX", "XXX", "XXX"),
    square4x4("XXXX", "XXXX", "XXXX", "XXXX"),
    rect3x4("XXXX", "XXXX", "XXXX"),
    rect4x3("XXX", "XXX", "XXX", "XXX"),
    lShape("X.", "X.", "XX"),
    jShape(".X", ".X", "XX"),
    lShapeUp("XX", "X.", "X."),
    lShapeUpLeft("XX", ".X", ".X"),
    lShape4("X.", "X.", "X.", "XX"),
    jShape4(".X", ".X", ".X", "XX"),
    miniL("X.", "XX"),
    miniJ(".X", "XX"),
    miniLUp("XX", "X."),
    cornerShape("XX", ".X"),
    sShape(".XX", "XX."),
    zShape("XX.", ".XX"),
    lFlat("X..", "XXX"),
    jFlat("..X", "XXX"),
    lFlatDown("XXX", "X.."),
    jFlatDown("XXX", "..X"),
    tUp(".X.", "XXX"),
    tDown("XXX", ".X."),
    tLeft(".X", "XX", ".X"),
    tRight("X.", "XX", "X."),
    sVertical("X.", "XX", ".X"),
    zVertical(".X", "XX", "X."),
    bigCornerTopLeft("XXX", "X..", "X.."),
    bigCornerTopRight("XXX", "..X", "..X"),
    bigCornerBottomLeft("X..", "X..", "XXX"),
    bigCornerBottomRight("..X", "..X", "XXX"),
    diagonal2Down("X.", ".X"),
    diagonal2Up(".X", "X."),
    diagonal3Down("X..", ".X.", "..X"),
    diagonal3Up("..X", ".X.", "X..");

    val shape = BlockShape(this, pattern.asList())
}

class BlockShape internal constructor(val type: BlockShapeType, pattern: List<String>) {
    /** Şeklin sol üst köşesine göre dolu hücreler. */
    val cells: List<GridPoint> = pattern.flatMapIndexed { row, line ->
        line.indices.filter { line[it] == 'X' }.map { GridPoint(row, it) }
    }
    val rowSpan = pattern.size
    val colSpan = pattern.first().length
}
