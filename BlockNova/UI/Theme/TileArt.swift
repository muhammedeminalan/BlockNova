// Tek bir bloğun ve boş tahtanın çizimi. Sahne de SwiftUI ekranları da buradan beslenir.

import UIKit

nonisolated enum TileArt {
    /// Görsel bloktan büyüktür; Nova'nın ışıması kenardan taşar.
    static let overflow: CGFloat = 1.4

    static func image(_ theme: Theme, color index: Int, side: CGFloat) -> UIImage {
        let margin = side * (overflow - 1) / 2
        return Drawing.image(size: CGSize(width: side * overflow, height: side * overflow)) { context in
            context.translateBy(x: margin, y: margin)
            draw(theme, color: index, side: side, in: context)
        }
    }

    /// `index`: temanın paletindeki sıra.
    static func draw(_ theme: Theme, color index: Int, side: CGFloat, in context: CGContext) {
        let color = theme.palette[index], second = theme.secondColor(index)
        switch theme.id {
        case .nova: drawNova(color, side, context)
        case .jole: drawJole(color, side, context)
        case .kristal: drawKristal(color, side, context)
        case .aslan: drawAslan(color, second, side, context)
        case .kartal: drawKartal(color, second, side, context)
        case .kanarya: drawKanarya(color, second, side, context)
        case .firtina: drawFirtina(color, second ?? color, side, context)
        }
    }

    /// İçinde yıldız yanan blok.
    private static func drawNova(_ color: UIColor, _ s: CGFloat, _ context: CGContext) {
        let body = roundedRect(s * 0.045, s * 0.045, s * 0.91, s * 0.91, s * 0.22)
        let center = CGPoint(x: s / 2, y: s / 2)
        context.fill(body, color, glow: s * 0.22)
        context.clipped(to: body) {
            context.radial(
                [color.mixed(with: .white, 0.62), color, color.mixed(with: UIColor(hex: 0x1A0636), 0.62)],
                center: center, radius: s * 0.72
            )
        }
        context.stroke(body, color.mixed(with: .white, 0.6).withAlphaComponent(0.9), width: s * 0.035)
        context.fill(Drawing.star(center: center, radius: s * 0.27), UIColor.white.withAlphaComponent(0.93))
    }

    /// Parlak, yumuşak şeker.
    private static func drawJole(_ color: UIColor, _ s: CGFloat, _ context: CGContext) {
        let inset = s * 0.045, width = s * 0.91
        context.fill(roundedRect(inset, inset * 1.5, width, width, s * 0.32), color.mixed(with: UIColor(hex: 0x3B1A6B), 0.32))
        context.clipped(to: roundedRect(inset, inset, width, s * 0.82, s * 0.32)) {
            context.linear(
                [color.mixed(with: .white, 0.34), color, color.mixed(with: .white, 0.12)],
                from: .zero, to: CGPoint(x: 0, y: s)
            )
        }
        context.fill(roundedRect(s * 0.17, s * 0.11, s * 0.66, s * 0.24, s * 0.12), UIColor.white.withAlphaComponent(0.55))
        let dot = CGRect(x: s * 0.705, y: s * 0.645, width: s * 0.11, height: s * 0.11)
        context.fill(UIBezierPath(ovalIn: dot), UIColor.white.withAlphaComponent(0.6))
    }

    /// Sekiz yüzlü kesme taş.
    private static func drawKristal(_ color: UIColor, _ s: CGFloat, _ context: CGContext) {
        let outer = octagon(from: s * 0.05, to: s * 0.95, cut: s * 0.2)
        let inner = octagon(from: s * 0.29, to: s * 0.71, cut: s * 0.12)
        let shades: [CGFloat] = [0.62, 0.2, -0.12, -0.5, -0.62, -0.34, 0.08, 0.44]
        for (index, shade) in shades.enumerated() {
            let next = (index + 1) % 8
            let facet = Drawing.polygon([outer[index], outer[next], inner[next], inner[index]])
            let tone = color.mixed(with: shade > 0 ? .white : UIColor(hex: 0x160010), abs(shade))
            context.fill(facet, tone)
            context.stroke(facet, tone, width: 0.6)
        }
        context.clipped(to: Drawing.polygon(inner)) {
            context.linear(
                [color.mixed(with: .white, 0.55), color, color.mixed(with: .white, 0.22)],
                from: CGPoint(x: s * 0.29, y: s * 0.29), to: CGPoint(x: s * 0.71, y: s * 0.71)
            )
        }
        let glint = [
            CGPoint(x: s * 0.41, y: s * 0.31), CGPoint(x: s * 0.52, y: s * 0.31),
            CGPoint(x: s * 0.31, y: s * 0.52), CGPoint(x: s * 0.31, y: s * 0.41),
        ]
        context.fill(Drawing.polygon(glint), UIColor.white.withAlphaComponent(0.8))
    }

    private static func octagon(from a: CGFloat, to b: CGFloat, cut: CGFloat) -> [CGPoint] {
        [
            CGPoint(x: a + cut, y: a), CGPoint(x: b - cut, y: a), CGPoint(x: b, y: a + cut), CGPoint(x: b, y: b - cut),
            CGPoint(x: b - cut, y: b), CGPoint(x: a + cut, y: b), CGPoint(x: a, y: b - cut), CGPoint(x: a, y: a + cut),
        ]
    }

    // MARK: - Tahta

    /// Çerçeve ve gölge için hücrelerin çevresinde bırakılan pay.
    static func boardMargin(cell: CGFloat) -> CGFloat { cell * 0.6 }

    static func board(_ theme: Theme, cell: CGFloat) -> UIImage {
        let side = cell * CGFloat(GameBoard.size)
        let margin = boardMargin(cell: cell)
        let u = cell / 44
        return Drawing.image(size: CGSize(width: side + margin * 2, height: side + margin * 2)) { context in
            context.translateBy(x: margin, y: margin)
            let shape = BoardShape(cell: cell)
            func frame(_ outset: CGFloat, _ radius: CGFloat, dy: CGFloat = 0) -> UIBezierPath { shape.frame(outset, radius, dy: dy) }
            func cells(inset: CGFloat, radius: CGFloat, _ draw: (UIBezierPath, CGRect) -> Void) {
                shape.cells(inset: inset, radius: radius) { path, rect, _ in draw(path, rect) }
            }

            switch theme.id {
            case .nova:
                context.fill(frame(9, 20), UIColor(hex: 0x0B0420).withAlphaComponent(0.8))
                context.stroke(frame(9, 20), UIColor(hex: 0x8D7BFF).withAlphaComponent(0.47), width: 1.5)
                cells(inset: 2, radius: 9) { path, _ in context.fill(path, UIColor.white.withAlphaComponent(0.05)) }
            case .jole:
                context.fill(frame(10, 28, dy: 6), UIColor(hex: 0x5B49A8).withAlphaComponent(0.2))
                context.fill(frame(10, 28), UIColor.white.withAlphaComponent(0.93))
                cells(inset: 2.5, radius: 13) { path, _ in context.fill(path, UIColor(hex: 0xE6E4FA)) }
            case .kristal:
                context.clipped(to: frame(13, 12)) {
                    context.linear(
                        [0xFFE6A6, 0xB57A2C, 0xF7D583, 0x8D5A1D].map { UIColor(hex: $0) },
                        from: .zero, to: CGPoint(x: side, y: side)
                    )
                }
                context.fill(frame(6, 7), UIColor(hex: 0x22040F))
                cells(inset: 1.5, radius: 4) { path, rect in
                    context.fill(path, UIColor(hex: 0x3D0D22))
                    context.fill(
                        UIBezierPath(rect: CGRect(x: rect.minX + 2, y: rect.minY + 2, width: rect.width - 4, height: 3 * u)),
                        UIColor.black.withAlphaComponent(0.25)
                    )
                }
            case .aslan: boardAslan(shape, context)
            case .kartal: boardKartal(shape, context)
            case .kanarya: boardKanarya(shape, context)
            case .firtina: boardFirtina(shape, context)
            }
        }
    }
}

/// Tahtanın çerçevesi ve hücreleri. Ölçüler 44 pt'lik hücreye göre yazılır.
nonisolated struct BoardShape {
    let cell: CGFloat
    var side: CGFloat { cell * CGFloat(GameBoard.size) }
    private var unit: CGFloat { cell / 44 }

    func frame(_ outset: CGFloat, _ radius: CGFloat, dy: CGFloat = 0) -> UIBezierPath {
        roundedRect(-outset * unit, (dy - outset) * unit, side + 2 * outset * unit, side + 2 * outset * unit, radius * unit)
    }

    func cells(inset: CGFloat, radius: CGFloat, _ draw: (UIBezierPath, CGRect, GridPoint) -> Void) {
        for point in GameBoard.allPoints {
            let rect = CGRect(x: CGFloat(point.col) * cell, y: CGFloat(point.row) * cell, width: cell, height: cell)
                .insetBy(dx: inset * unit, dy: inset * unit)
            draw(roundedRect(rect.minX, rect.minY, rect.width, rect.height, radius * unit), rect, point)
        }
    }
}
