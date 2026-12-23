// Aslan, Kartal, Kanarya ve Fırtına'nın blokları ve tahtaları.

import UIKit

nonisolated extension TileArt {
    /// Bloğun üst yüzü; altından koyu kalınlığı görünür.
    private static func face(_ s: CGFloat, _ radius: CGFloat, base: UIColor, _ context: CGContext) -> UIBezierPath {
        context.fill(roundedRect(s * 0.015, s * 0.03, s * 0.97, s * 0.96, s * radius), base)
        return roundedRect(s * 0.015, s * 0.015, s * 0.97, s * 0.9, s * radius)
    }

    private static func fill(_ rect: CGRect, _ color: UIColor, _ context: CGContext) {
        context.fill(UIBezierPath(rect: rect), color)
    }

    /// Dikine ikiye bölünmüş, altın kenarlı mine.
    static func drawAslan(_ color: UIColor, _ second: UIColor?, _ s: CGFloat, _ context: CGContext) {
        let top = face(s, 0.17, base: (second ?? color).mixed(with: UIColor(hex: 0x2B0006), 0.55), context)
        context.clipped(to: top) {
            fill(CGRect(x: 0, y: 0, width: s, height: s), color, context)
            if let second { fill(CGRect(x: s / 2, y: 0, width: s / 2, height: s), second, context) }
            context.linear(
                [UIColor.white.withAlphaComponent(0.4), UIColor.white.withAlphaComponent(0), UIColor.black.withAlphaComponent(0.19)],
                from: .zero, to: CGPoint(x: 0, y: s)
            )
        }
        let rim = second == nil ? color.mixed(with: .white, 0.55) : UIColor(hex: 0xFFF3D6)
        context.stroke(roundedRect(s * 0.13, s * 0.12, s * 0.74, s * 0.7, s * 0.12), rim.withAlphaComponent(0.82), width: s * 0.035)
        context.stroke(top, UIColor(hex: 0xFFE9AD), width: s * 0.022)
    }

    /// Keskin köşeli; ya çizgili ya da kanat işaretli.
    static func drawKartal(_ color: UIColor, _ second: UIColor?, _ s: CGFloat, _ context: CGContext) {
        let isWhite = color == UIColor(hex: 0xFFFFFF), dark = UIColor(hex: 0x17171A)
        let top = face(s, 0.09, base: isWhite ? UIColor(hex: 0x8B8D98) : .black, context)
        context.clipped(to: top) {
            fill(CGRect(x: 0, y: 0, width: s, height: s), color, context)
            if let second {
                for x in [0.2, 0.6] { fill(CGRect(x: s * x, y: 0, width: s * 0.2, height: s), second, context) }
            }
            context.polygon(isWhite && second == nil ? dark.withAlphaComponent(0.05) : UIColor.white.withAlphaComponent(0.15), (0, 0), (s, 0), (0, s))
        }
        context.stroke(top, isWhite ? dark : UIColor.white.withAlphaComponent(0.4), width: s * (isWhite ? 0.035 : 0.02))
        guard second == nil else { return }
        let isPale = isWhite || color == UIColor(hex: 0xF2B01E)
        let wings = Drawing.path { path in
            for y in [0.4, 0.56] {
                path.move(to: CGPoint(x: s * 0.27, y: s * (y - 0.1)))
                path.addLine(to: CGPoint(x: s * 0.5, y: s * (y + 0.08)))
                path.addLine(to: CGPoint(x: s * 0.73, y: s * (y - 0.1)))
            }
        }
        context.stroke(wings, (isPale ? dark : .white).withAlphaComponent(0.9), width: s * 0.075)
    }

    /// Yuvarlak, parlak; bazıları çubuklu.
    static func drawKanarya(_ color: UIColor, _ second: UIColor?, _ s: CGFloat, _ context: CGContext) {
        let navy = UIColor(hex: 0x0B2263)
        let top = face(s, 0.3, base: color.mixed(with: navy, 0.5), context)
        context.clipped(to: top) {
            fill(CGRect(x: 0, y: 0, width: s, height: s), color, context)
            if let second {
                for x in [0.17, 0.61] { fill(CGRect(x: s * x, y: 0, width: s * 0.22, height: s), second, context) }
            }
            context.linear(
                [UIColor.white.withAlphaComponent(0.33), UIColor.white.withAlphaComponent(0), navy.withAlphaComponent(0.13)],
                from: .zero, to: CGPoint(x: 0, y: s)
            )
        }
        context.fill(roundedRect(s * 0.17, s * 0.1, s * 0.66, s * 0.2, s * 0.1), UIColor.white.withAlphaComponent(0.6))
        let rim = second == nil ? color.mixed(with: .white, 0.6).withAlphaComponent(0.9) : UIColor(hex: 0xFFF6A0)
        context.stroke(roundedRect(s * 0.023, s * 0.023, s * 0.954, s * 0.885, s * 0.29), rim, width: s * 0.03)
    }

    /// Altında köpüklü bir dalga taşır.
    static func drawFirtina(_ color: UIColor, _ second: UIColor, _ s: CGFloat, _ context: CGContext) {
        let deep = UIColor(hex: 0x061526)
        let top = face(s, 0.22, base: second.mixed(with: deep, 0.5), context)
        func wave(_ y: CGFloat, _ color: UIColor) {
            let path = Drawing.path { path in
                path.move(to: CGPoint(x: 0, y: s))
                path.addLine(to: CGPoint(x: 0, y: s * y))
                path.addCurve(to: CGPoint(x: s / 2, y: s * y), controlPoint1: CGPoint(x: s * 0.2, y: s * (y - 0.2)), controlPoint2: CGPoint(x: s * 0.34, y: s * (y - 0.18)))
                path.addCurve(to: CGPoint(x: s, y: s * (y - 0.02)), controlPoint1: CGPoint(x: s * 0.66, y: s * (y + 0.18)), controlPoint2: CGPoint(x: s * 0.8, y: s * (y + 0.16)))
                path.addLine(to: CGPoint(x: s, y: s))
                path.close()
            }
            context.fill(path, color)
        }
        context.clipped(to: top) {
            context.linear([color.mixed(with: .white, 0.28), color], from: .zero, to: CGPoint(x: 0, y: s))
            wave(0.52, UIColor.white.withAlphaComponent(0.88))
            wave(0.585, second)
            wave(0.8, second.mixed(with: deep, 0.22))
        }
        context.fill(roundedRect(s * 0.17, s * 0.11, s * 0.4, s * 0.12, s * 0.06), UIColor.white.withAlphaComponent(0.5))
        context.stroke(roundedRect(s * 0.019, s * 0.019, s * 0.962, s * 0.89, s * 0.21), UIColor.white.withAlphaComponent(0.45), width: s * 0.028)
    }

    // MARK: - Tepsi

    /// Bekleyen parçaların altındaki plaka; hareketli arka plan parçalara karışmasın diye tahtayla aynı renktedir.
    static func tray(_ theme: Theme, size: CGSize, cell: CGFloat) -> UIImage? {
        guard let ground = theme.ground.first else { return nil }
        let u = cell / 44
        let (radius, rim, width): (CGFloat, UIColor, CGFloat) = switch theme.id {
        case .kartal: (8, MascotArt.ink, 4)
        case .kanarya: (26, .white, 4)
        case .firtina: (20, theme.accent.withAlphaComponent(0.7), 2.5)
        default: (16, theme.accent.withAlphaComponent(0.8), 2.5)
        }
        return Drawing.image(size: size) { context in
            let inset = width * u / 2
            let plate = roundedRect(inset, inset, size.width - inset * 2, size.height - inset * 2, radius * u)
            context.fill(plate, ground)
            context.stroke(plate, rim, width: width * u)
        }
    }

    // MARK: - Tahtalar

    static func boardAslan(_ board: BoardShape, _ context: CGContext) {
        context.clipped(to: board.frame(10, 16)) {
            context.linear([0xFDB913, 0xC8102E, 0xFDB913].map { UIColor(hex: $0) }, from: .zero, to: CGPoint(x: board.side, y: board.side))
        }
        context.fill(board.frame(6, 12), UIColor(hex: 0x0B0406))
        board.cells(inset: 1.5, radius: 7) { path, _, point in
            context.fill(path, Theme.aslan.ground[point.col % 2])
        }
    }

    static func boardKartal(_ board: BoardShape, _ context: CGContext) {
        context.fill(board.frame(10, 8, dy: 6), UIColor(hex: 0x17171A).withAlphaComponent(0.2))
        context.fill(board.frame(10, 8), UIColor(hex: 0x17171A))
        context.fill(board.frame(5, 4), UIColor(hex: 0x7C818F))
        board.cells(inset: 1, radius: 1) { path, _, point in
            context.fill(path, Theme.kartal.ground[(point.row + point.col) % 2])
        }
    }

    static func boardKanarya(_ board: BoardShape, _ context: CGContext) {
        context.fill(board.frame(10, 26, dy: 6), UIColor(hex: 0xB57A00).withAlphaComponent(0.33))
        context.fill(board.frame(10, 26), .white)
        context.fill(board.frame(5, 21), UIColor(hex: 0x071740))
        board.cells(inset: 2, radius: 13) { path, _, point in
            context.fill(path, Theme.kanarya.ground[point.col % 2])
        }
    }

    static func boardFirtina(_ board: BoardShape, _ context: CGContext) {
        context.clipped(to: board.frame(10, 20)) {
            context.linear([UIColor(hex: 0xB0264D), UIColor(hex: 0x3FB4E8)], from: .zero, to: CGPoint(x: 0, y: board.side))
        }
        context.fill(board.frame(6, 16), UIColor(hex: 0x070F1C))
        board.cells(inset: 2, radius: 9) { path, _, point in
            context.fill(path, Theme.firtina.ground[0].mixed(with: Theme.firtina.ground[1], CGFloat(point.row) / 7))
        }
    }
}
