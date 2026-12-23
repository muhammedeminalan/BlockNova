// Aslan, kartal, kanarya ve takanın çizimleri. Ana ekran bunları parça parça canlandırır;
// uygulama simgeleri aynı parçaları üst üste çizer. Başlangıç noktası ortadadır, y aşağı artar.

import UIKit

nonisolated enum MascotArt {
    static let ink = UIColor(hex: 0x17171A)
    static let navy = UIColor(hex: 0x12389C)

    static func eye(_ c: CGContext, radius r: CGFloat, color: UIColor) {
        c.dot(0, 0, r, color)
        c.dot(r * 0.3, -r * 0.35, r * 0.34, .white)
    }

    static func eyeColor(_ id: Theme.ID) -> UIColor {
        switch id {
        case .aslan: UIColor(hex: 0x1A0508)
        case .kanarya: UIColor(hex: 0x0A1F4D)
        default: ink
        }
    }

    private static func curve(_ c: CGContext, _ color: UIColor, width: CGFloat, _ x: CGFloat, _ y: CGFloat, _ steps: [(CGFloat, CGFloat, CGFloat, CGFloat)]) {
        c.stroke(Drawing.path { path in
            path.move(to: CGPoint(x: x, y: y))
            for step in steps { path.addQuadCurve(to: CGPoint(x: step.2, y: step.3), controlPoint: CGPoint(x: step.0, y: step.1)) }
        }, color, width: width)
    }

    private static func gradientBox(_ c: CGContext, _ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ r: CGFloat, _ colors: [UInt32]) {
        c.clipped(to: roundedRect(x, y, w, h, r)) {
            c.linear(colors.map { UIColor(hex: $0) }, from: CGPoint(x: 0, y: y), to: CGPoint(x: 0, y: y + h))
        }
    }

    // MARK: - Aslan

    static let maneLayers = 3

    static func mane(_ c: CGContext, layer: Int) {
        let (count, reach, hex, turn) = [(16, 126.0, 0x8F0A22, 0.0), (16, 110.0, 0xE4002B, 0.2), (14, 94.0, 0xFF8A1C, 0.1)][layer]
        for index in 0..<count {
            let angle = Double(index) * 2 * .pi / Double(count) + turn
            func point(_ offset: Double, _ radius: Double) -> CGPoint { CGPoint(x: cos(angle + offset) * radius, y: sin(angle + offset) * radius) }
            c.fill(Drawing.path { path in
                path.move(to: point(-0.3, 52))
                path.addQuadCurve(to: point(0, reach), controlPoint: point(-0.2, reach * 0.95))
                path.addQuadCurve(to: point(0.3, 52), controlPoint: point(0.2, reach * 0.8))
                path.close()
            }, UIColor(hex: UInt32(hex)))
        }
    }

    static func lionFace(_ c: CGContext) {
        let gold = UIColor(hex: 0xFDB913), shade = UIColor(hex: 0xC57E00), cream = UIColor(hex: 0xFFF3D6), dark = UIColor(hex: 0x7A0A1E)
        for x in [-52.0, 52.0] {
            c.dot(x, -52, 19, gold)
            c.dot(x, -52, 10, UIColor(hex: 0xC8102E))
        }
        c.fill(roundedRect(-62, -54, 124, 118, 34), shade)
        gradientBox(c, -62, -60, 124, 116, 34, [0xFFDF73, 0xFDB913])
        for x in [-17.0, 17.0] { c.oval(x, 26, 23, 19, cream) }
        c.polygon(dark, (-15, 4), (15, 4), (0, 19))
        curve(c, dark, width: 4, 0, 18, [(0, 23, 0, 28)])
        curve(c, dark, width: 4, -15, 30, [(-7, 38, 0, 28), (7, 38, 15, 30)])
        for side in [-1.0, 1.0] {
            curve(c, dark, width: 7, side * 42, -36, [(side * 30, -32, side * 17, -28)])
            for y in [20.0, 28.0] { c.dot(side * 22, y, 2, shade) }
        }
    }

    // MARK: - Kartal

    static func feather(_ c: CGContext, length s: CGFloat, color: UIColor, edge: UIColor) {
        let vane = Drawing.path { path in
            path.move(to: CGPoint(x: 0, y: -s))
            path.addQuadCurve(to: CGPoint(x: s * 0.13, y: s * 0.7), controlPoint: CGPoint(x: s * 0.52, y: -s * 0.3))
            path.addLine(to: CGPoint(x: 0, y: s * 0.8))
            path.addLine(to: CGPoint(x: -s * 0.13, y: s * 0.7))
            path.addQuadCurve(to: CGPoint(x: 0, y: -s), controlPoint: CGPoint(x: -s * 0.46, y: -s * 0.2))
        }
        c.fill(vane, color)
        c.stroke(vane, edge, width: max(0.8, s * 0.05))
        curve(c, edge, width: max(0.8, s * 0.05), 0, -s * 0.7, [(0, 0, 0, s * 1.12)])
    }

    /// Omuz başlangıç noktasındadır; tüyler buradan yelpaze gibi açılır.
    static func wing(_ c: CGContext, side: CGFloat, length: CGFloat, colors: [UIColor], edge: UIColor) {
        for index in (0..<7).reversed() {
            let step = CGFloat(index)
            c.at(0, 0, angle: side * (0.62 + step * 0.235)) {
                c.at(0, -length * (1.02 - step * 0.06)) {
                    feather(c, length: length * (0.62 - step * 0.035), color: colors[index % colors.count], edge: edge)
                }
            }
        }
    }

    static func eagleWing(_ c: CGContext, side: CGFloat) {
        wing(c, side: side, length: 76, colors: [ink, UIColor(hex: 0x2A2B31), .white], edge: UIColor(hex: 0x8B8D98))
    }

    static func eagleBody(_ c: CGContext) {
        for angle in [-0.4, -0.13, 0.13, 0.4] {
            c.at(0, 38, angle: .pi + angle) { c.at(0, -44) { feather(c, length: 25, color: .white, edge: ink) } }
        }
        c.fill(roundedRect(-43, -28, 86, 98, 25), ink)
        for row in 0..<3 {
            for column in -1...1 {
                let x = CGFloat(column) * 19 + (row == 1 ? 9 : 0), y = 32 + CGFloat(row) * 12
                guard abs(x) < 26 else { continue }
                c.stroke(UIBezierPath(arcCenter: CGPoint(x: x, y: y), radius: 7.5, startAngle: 0.2, endAngle: .pi - 0.2, clockwise: true), UIColor(hex: 0x5D5F69), width: 2.8)
            }
        }
        for index in -2...2 {
            c.at(CGFloat(index) * 16, 13, angle: .pi - CGFloat(index) * 0.12) { feather(c, length: 14, color: .white, edge: UIColor(hex: 0xC6C8D0)) }
        }
        c.fill(roundedRect(-41, -71, 82, 82, 26), UIColor(hex: 0xC6C8D0))
        c.fill(roundedRect(-41, -75, 82, 80, 26), .white)
        c.stroke(roundedRect(-41, -75, 82, 80, 26), ink, width: 3)
        for side in [-1.0, 1.0] { c.polygon(ink, (side * 35, -60), (side * 6.5, -48), (side * 6.5, -41), (side * 35, -50)) }
        c.fill(Drawing.path { path in
            path.move(to: CGPoint(x: -13, y: -32))
            path.addQuadCurve(to: CGPoint(x: 13, y: -32), controlPoint: CGPoint(x: 0, y: -41))
            path.addQuadCurve(to: CGPoint(x: 0, y: 2), controlPoint: CGPoint(x: 14, y: -13))
            path.addQuadCurve(to: CGPoint(x: -13, y: -32), controlPoint: CGPoint(x: -14, y: -13))
        }, UIColor(hex: 0xF2B01E))
        curve(c, UIColor(hex: 0xA86F00), width: 2.3, -12, -22, [(0, -14, 12, -22)])
    }

    /// Kombo olunca ekrandan geçen kartalın üstten görünen gövdesi.
    static func flyingEagle(_ c: CGContext) {
        for angle in [-0.35, 0, 0.35] {
            c.at(0, 0, angle: .pi + angle) { c.at(0, -77) { feather(c, length: 42, color: .white, edge: ink) } }
        }
        c.oval(0, 0, 30, 60, ink)
        c.oval(0, -56, 23, 28, .white)
        c.polygon(UIColor(hex: 0xF2B01E), (-10, -77), (10, -77), (0, -101))
    }

    // MARK: - Kanarya

    static func perch(_ c: CGContext) {
        let bar = roundedRect(-130, 82, 260, 16, 8)
        c.fill(bar, UIColor(hex: 0x0B2263))
        c.clipped(to: bar) {
            for index in 0..<9 { c.fill(UIBezierPath(rect: CGRect(x: -118 + CGFloat(index) * 28, y: 82, width: 12, height: 16)), .white) }
        }
    }

    static func canaryTail(_ c: CGContext) {
        for side in [-24.0, 24.0] {
            for toe in [-8.0, 0, 8] { c.fill(roundedRect(side + toe - 3, 70, 7, 22, 3), UIColor(hex: 0xFF8A1F)) }
        }
        c.polygon(navy, (-20, 60), (20, 60), (30, 122), (0, 112), (-30, 122))
    }

    /// Omuz başlangıç noktasındadır.
    static func canaryWing(_ c: CGContext, side: CGFloat) {
        for (step, hex) in [(2.0, 0x0B2263), (1.0, 0x12389C), (0.0, 0x2F6BFF)] as [(CGFloat, UInt32)] {
            c.oval(side * (12 + step * 7), 20 + step * 7, 17, 40 - step * 3, UIColor(hex: hex), angle: -side * 0.35)
        }
    }

    static func canaryBody(_ c: CGContext) {
        for lean in [-0.55, 0, 0.55] {
            curve(c, navy, width: 9, lean * 14, -70, [(lean * 20, -92, lean * 52, -100 + abs(lean) * 18)])
        }
        c.fill(roundedRect(-70, -68, 140, 146, 56), UIColor(hex: 0xD99A00))
        gradientBox(c, -70, -74, 140, 144, 56, [0xFFF36B, 0xFFE100, 0xFFC91A])
        c.stroke(roundedRect(-70, -74, 140, 144, 56), UIColor.white.withAlphaComponent(0.6), width: 4)
        c.oval(0, 42, 40, 24, UIColor(hex: 0xFFFBE0))
        for x in [-48.0, 48.0] { c.oval(x, 4, 11, 7, UIColor(hex: 0xFF8A1F).withAlphaComponent(0.4)) }
    }

    static func lowerBeak(_ c: CGContext) { c.polygon(UIColor(hex: 0xD96A00), (-13, 2), (13, 2), (0, 17)) }
    static func upperBeak(_ c: CGContext) { c.polygon(UIColor(hex: 0xFF8A1F), (-17, -3), (0, -15), (17, -3), (0, 9)) }

    static func musicNote(_ c: CGContext) {
        c.oval(-5, 12, 9, 7, navy, angle: -0.3)
        curve(c, navy, width: 4, 2, 10, [(2, -3, 2, -16), (7, -8, 15, -6)])
    }

    /// Kırılan bloktan havalanan kuş; sağa bakar, kanadı ayrı çizilir.
    static func smallBird(_ c: CGContext, size s: CGFloat, color: UIColor) {
        c.polygon(UIColor(hex: 0x2F6BFF), (-s * 0.8, -s * 0.1), (-s * 1.6, -s * 0.35), (-s * 1.45, s * 0.25))
        c.oval(0, 0, s, s * 0.82, color)
        c.dot(s * 0.7, -s * 0.5, s * 0.58, color)
        c.polygon(UIColor(hex: 0xFF8A1F), (s * 1.15, -s * 0.68), (s * 1.75, -s * 0.42), (s * 1.15, -s * 0.28))
        c.dot(s * 0.86, -s * 0.6, s * 0.12, UIColor(hex: 0x0A1F4D))
    }

    static func smallWing(_ c: CGContext, size s: CGFloat) { c.oval(-s * 0.35, -s * 0.45, s * 0.42, s * 0.8, UIColor(hex: 0x2F6BFF), angle: -0.5) }

    // MARK: - Fırtına

    static func boat(_ c: CGContext) {
        let bordo = UIColor(hex: 0x9C1B3F), blue = UIColor(hex: 0x3FB4E8)
        c.fill(UIBezierPath(rect: CGRect(x: -4, y: -112, width: 8, height: 112)), UIColor(hex: 0xE9D3B0))
        c.clipped(to: Drawing.polygon([CGPoint(x: 8, y: -104), CGPoint(x: 8, y: -24), CGPoint(x: 78, y: -24)])) {
            for index in 0..<4 {
                c.fill(UIBezierPath(rect: CGRect(x: 0, y: -104 + CGFloat(index) * 20, width: 90, height: 20)), index.isMultiple(of: 2) ? bordo : blue)
            }
        }
        c.fill(Drawing.path { path in
            path.move(to: CGPoint(x: 0, y: -112))
            path.addQuadCurve(to: CGPoint(x: -36, y: -110), controlPoint: CGPoint(x: -18, y: -121))
            path.addLine(to: CGPoint(x: -36, y: -94))
            path.addQuadCurve(to: CGPoint(x: 0, y: -96), controlPoint: CGPoint(x: -18, y: -105))
        }, bordo)
        c.fill(roundedRect(-62, -42, 46, 46, 7), UIColor(hex: 0xEAF6FC))
        c.fill(roundedRect(-66, -50, 54, 12, 5), blue)
        c.fill(roundedRect(-53, -30, 28, 18, 5), UIColor(hex: 0x12304F))
        let hull = Drawing.path { path in
            path.move(to: CGPoint(x: -104, y: -14))
            path.addQuadCurve(to: CGPoint(x: 0, y: 2), controlPoint: CGPoint(x: -60, y: 6))
            path.addQuadCurve(to: CGPoint(x: 116, y: -26), controlPoint: CGPoint(x: 66, y: 4))
            path.addQuadCurve(to: CGPoint(x: 56, y: 58), controlPoint: CGPoint(x: 100, y: 46))
            path.addLine(to: CGPoint(x: -62, y: 58))
            path.addQuadCurve(to: CGPoint(x: -104, y: -14), controlPoint: CGPoint(x: -96, y: 36))
        }
        c.clipped(to: hull) {
            c.linear([UIColor(hex: 0xC4355E), UIColor(hex: 0x7A1230)], from: CGPoint(x: 0, y: -20), to: CGPoint(x: 0, y: 58))
            curve(c, blue, width: 14, -120, 15, [(0, 41, 130, 1)])
        }
        c.at(72, 14) { eye(c, radius: 7, color: UIColor(hex: 0x0D1F33)) }
    }

    /// Yatayda `length` aralıkla kendini tekrarlayan su şeridi; üst kenarı ortalama y = 0'dadır.
    static func water(_ c: CGContext, width: CGFloat, depth: CGFloat, length: CGFloat, height: CGFloat, color: UIColor, phase: CGFloat = 0) {
        c.fill(Drawing.path { path in
            path.move(to: CGPoint(x: 0, y: depth))
            for x in stride(from: 0, through: width + 4, by: 4) {
                let angle = x / length * 2 * .pi + phase
                path.addLine(to: CGPoint(x: x, y: (sin(angle) + sin(angle * 2 + 1) * 0.3) * height))
            }
            path.addLine(to: CGPoint(x: width + 4, y: depth))
            path.close()
        }, color)
    }

    static let boatWaves: [(y: CGFloat, color: UInt32)] = [(44, 0x74D3F2), (56, 0x3FB4E8), (74, 0x1F6FB5)]
    static let boatWaveLength: CGFloat = 120
    static let boatPool = CGRect(x: -146, y: -16, width: 292, height: 124)

    /// Sağa bakan hamsi.
    static func anchovy(_ c: CGContext, size s: CGFloat) {
        c.polygon(UIColor(hex: 0x7FA9C4), (-s * 1.1, 0), (-s * 1.8, -s * 0.45), (-s * 1.8, s * 0.45))
        c.oval(0, 0, s * 1.3, s * 0.42, UIColor(hex: 0xDCEAF3))
        c.oval(0, -s * 0.14, s * 1.2, s * 0.24, UIColor(hex: 0x4F86AD))
        c.dot(s * 0.85, -s * 0.04, s * 0.12, UIColor(hex: 0x0D1F33))
    }

    // MARK: - Simge

    /// Hareketsiz hâli; uygulama simgelerinde kullanılır.
    static func draw(_ id: Theme.ID, in c: CGContext) {
        func eyes(_ x: CGFloat, _ y: CGFloat, _ radius: CGFloat) {
            for side in [-x, x] { c.at(side, y) { eye(c, radius: radius, color: eyeColor(id)) } }
        }
        switch id {
        case .nova, .jole, .kristal:
            break
        case .aslan:
            for layer in 0..<maneLayers { mane(c, layer: layer) }
            lionFace(c)
            eyes(28, -14, 9)
        case .kartal:
            for side in [-1.0, 1.0] { c.at(side * 28, 22) { eagleWing(c, side: side) } }
            eagleBody(c)
            eyes(18.5, -39, 8)
        case .kanarya:
            perch(c)
            canaryTail(c)
            for side in [-1.0, 1.0] { c.at(side * 62, 6, angle: side * 0.2) { canaryWing(c, side: side) } }
            canaryBody(c)
            lowerBeak(c)
            upperBeak(c)
            eyes(31, -20, 11)
        case .firtina:
            c.at(0, 8, angle: -0.04) { boat(c) }
            c.clipped(to: UIBezierPath(ovalIn: boatPool)) {
                for (index, wave) in boatWaves.enumerated() {
                    c.at(-150, wave.y) { water(c, width: 300, depth: 80, length: boatWaveLength, height: 7, color: UIColor(hex: wave.color), phase: CGFloat(index) * 2) }
                }
            }
        }
    }
}
