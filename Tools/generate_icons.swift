// Uygulama simgelerini çizer; renkler, kristal ve maskotlar, oyunun kendi tema kodundan gelir.
//
// Proje kökünde, bir simülatör açıkken:
//   mkdir -p /tmp/icons && cp Tools/generate_icons.swift /tmp/icons/main.swift
//   xcrun -sdk iphonesimulator swiftc -swift-version 6 -default-isolation MainActor -target arm64-apple-ios18.0-simulator \
//     /tmp/icons/main.swift BlockNova/UI/Theme/{Theme,Theme+Fan,Drawing,TileArt,TileArt+Fan,MascotArt}.swift BlockNova/Game/Models/*.swift \
//     BlockNova/Game/Logic/GameBoard.swift -o /tmp/icons/run
//   xcrun simctl spawn booted /tmp/icons/run "$PWD/BlockNova/Resources/Assets.xcassets"

import UIKit

let S: CGFloat = 1024
func hex(_ v: UInt32, _ a: CGFloat = 1) -> UIColor { UIColor(hex: v).withAlphaComponent(a) }
struct Rng { var s: UInt64; mutating func next() -> CGFloat { s = s &* 6364136223846793005 &+ 1442695040888963407; return CGFloat(s >> 40) / CGFloat(1 << 24) } }

func tile(_ t: Theme, _ color: Int, _ center: CGPoint, _ side: CGFloat, _ angle: CGFloat = 0, _ c: CGContext) {
    c.saveGState(); c.translateBy(x: center.x, y: center.y); c.rotate(by: angle * .pi / 180); c.translateBy(x: -side / 2, y: -side / 2)
    TileArt.draw(t, color: color, side: side, in: c); c.restoreGState()
}
func fade(_ colors: [UIColor], _ center: CGPoint, _ r: CGFloat, _ c: CGContext) {
    c.saveGState(); c.addEllipse(in: CGRect(x: center.x - r, y: center.y - r, width: 2 * r, height: 2 * r)); c.clip()
    c.radial(colors, center: center, radius: r); c.restoreGState()
}
func sparkle(_ p: CGPoint, _ r: CGFloat, _ color: UIColor, _ c: CGContext) { c.fill(Drawing.star(center: p, radius: r), color, glow: r * 0.5) }

/// TileArt.drawJole ile aynı şekil; yanaklarla çakışan parlak nokta yok, ışık biraz daha zengin.
func jelly(_ color: UIColor, _ m: CGPoint, _ s: CGFloat, _ angle: CGFloat, _ c: CGContext) {
    c.saveGState(); c.translateBy(x: m.x, y: m.y); c.rotate(by: angle * .pi / 180); c.translateBy(x: -s / 2, y: -s / 2)
    let i = s * 0.045, w = s * 0.91
    c.fill(roundedRect(i, i * 1.5, w, w, s * 0.32), color.mixed(with: hex(0x3B1A6B), 0.34))
    let top = roundedRect(i, i, w, s * 0.82, s * 0.32)
    c.clipped(to: top) {
        c.linear([color.mixed(with: .white, 0.38), color, color.mixed(with: .white, 0.1)], from: .zero, to: CGPoint(x: 0, y: s))
        c.stroke(top, UIColor.white.withAlphaComponent(0.28), width: s * 0.03)
    }
    c.clipped(to: roundedRect(s * 0.17, s * 0.1, s * 0.66, s * 0.22, s * 0.11)) { c.linear([UIColor.white.withAlphaComponent(0.8), UIColor.white.withAlphaComponent(0.25)], from: CGPoint(x: 0, y: s * 0.1), to: CGPoint(x: 0, y: s * 0.32)) }
    face(CGPoint(x: s / 2, y: s * 0.51), s, blush: color.mixed(with: hex(0xFF1F5A), 0.55), c)
    c.restoreGState()
}
/// Nova bloğu: ortası bembeyaz yanan, kenarı pembeye dönen yıldız taşı.
func star(_ m: CGPoint, _ s: CGFloat, _ colors: [UIColor], _ rim: UIColor, _ c: CGContext) {
    let body = roundedRect(m.x - s / 2, m.y - s / 2, s, s, s * 0.25)
    c.fill(body, colors[1], glow: s * 0.3)
    c.clipped(to: body) { c.radial(colors, center: m, radius: s * 0.7)
        c.linear([UIColor.white.withAlphaComponent(0.3), UIColor.white.withAlphaComponent(0)], from: CGPoint(x: m.x, y: m.y - s / 2), to: CGPoint(x: m.x, y: m.y - s * 0.12)) }
    let edge = s * 0.036; c.stroke(roundedRect(m.x - s / 2 + edge / 2, m.y - s / 2 + edge / 2, s - edge, s - edge, s * 0.235), rim, width: edge)
    c.fill(Drawing.star(center: m, radius: s * 0.36), .white, glow: s * 0.1)
}

// MARK: zeminler
func novaBack(_ c: CGContext, _ focus: CGPoint) {
    c.linear([hex(0x2A0F63), hex(0x3B1272), hex(0x12062E)], from: .zero, to: CGPoint(x: S * 0.35, y: S))
    fade([hex(0xFF5E9A, 0.5), hex(0xFF5E9A, 0)], CGPoint(x: S * 0.08, y: S * 0.95), S * 0.62, c)
    fade([hex(0x3E7BFF, 0.5), hex(0x3E7BFF, 0)], CGPoint(x: S * 0.98, y: S * 0.08), S * 0.6, c)
    var r = Rng(s: 11)
    for _ in 0..<46 { let p = CGPoint(x: r.next() * S, y: r.next() * S), q = 2 + r.next() * 5
        c.fill(UIBezierPath(ovalIn: CGRect(x: p.x, y: p.y, width: q, height: q)), UIColor.white.withAlphaComponent(0.35 + r.next() * 0.5)) }
    fade([hex(0xFFB05A, 0.75), hex(0xFF6A3D, 0.28), hex(0xFF6A3D, 0)], focus, S * 0.6, c)
}
func beam(_ from: CGPoint, _ to: CGPoint, _ w: CGFloat, _ color: UIColor, _ c: CGContext) {
    // ortasi kalin, uclari sivri isik
    let dx = to.x - from.x, dy = to.y - from.y, l = hypot(dx, dy), n = CGPoint(x: -dy / l * w / 2, y: dx / l * w / 2)
    let m = CGPoint(x: (from.x + to.x) / 2, y: (from.y + to.y) / 2)
    c.fill(Drawing.polygon([from, CGPoint(x: m.x + n.x, y: m.y + n.y), to, CGPoint(x: m.x - n.x, y: m.y - n.y)]), color, glow: w * 0.7)
}
func cloud(_ p: CGPoint, _ w: CGFloat, _ a: CGFloat, _ c: CGContext) {
    let path = UIBezierPath()
    for (x, y, r) in [(-0.34, 0.02, 0.16), (-0.1, -0.09, 0.23), (0.16, -0.05, 0.19), (0.36, 0.04, 0.14)] as [(CGFloat, CGFloat, CGFloat)] {
        path.append(UIBezierPath(ovalIn: CGRect(x: p.x + (x - r) * w, y: p.y + (y - r) * w, width: 2 * r * w, height: 2 * r * w))) }
    path.append(roundedRect(p.x - 0.5 * w, p.y, w, 0.18 * w, 0.09 * w))
    c.setFillColor(UIColor.white.withAlphaComponent(a).cgColor); c.addPath(path.cgPath); c.fillPath()
}
func joleBack(_ c: CGContext) {
    c.linear([hex(0x4FC3FF), hex(0xA6E4FF), hex(0xFFF0CF)], from: .zero, to: CGPoint(x: 0, y: S))
    c.fill(UIBezierPath(ovalIn: CGRect(x: -S * 0.3, y: S * 0.78, width: S * 1.05, height: S * 0.6)), hex(0xFF9CCB))
    c.fill(UIBezierPath(ovalIn: CGRect(x: S * 0.36, y: S * 0.83, width: S * 1.05, height: S * 0.6)), hex(0xFFC46B))
}
func face(_ m: CGPoint, _ s: CGFloat, blush: UIColor, _ c: CGContext) {
    let ink = hex(0x2A1748)
    for sx in [-1, 1] as [CGFloat] {
        let e = CGPoint(x: m.x + sx * s * 0.17, y: m.y + s * 0.02)
        c.fill(UIBezierPath(ovalIn: CGRect(x: m.x + sx * s * 0.31 - s * 0.075, y: m.y + s * 0.125, width: s * 0.15, height: s * 0.085)), blush.withAlphaComponent(0.55))
        c.fill(UIBezierPath(ovalIn: CGRect(x: e.x - s * 0.062, y: e.y - s * 0.085, width: s * 0.124, height: s * 0.17)), ink)
        c.fill(UIBezierPath(ovalIn: CGRect(x: e.x - s * 0.008, y: e.y - s * 0.062, width: s * 0.045, height: s * 0.055)), .white)
    }
    let w = s * 0.105, y = m.y + s * 0.125
    let mouth = UIBezierPath(); mouth.move(to: CGPoint(x: m.x - w, y: y)); mouth.addLine(to: CGPoint(x: m.x + w, y: y))
    mouth.addArc(withCenter: CGPoint(x: m.x, y: y), radius: w, startAngle: 0, endAngle: .pi, clockwise: true); mouth.close()
    c.fill(mouth, ink); c.stroke(mouth, ink, width: s * 0.03)
    c.clipped(to: mouth) { c.fill(UIBezierPath(ovalIn: CGRect(x: m.x - w * 0.62, y: y + w * 0.42, width: w * 1.24, height: w)), hex(0xFF6B86)) }
}
func kristalBack(_ c: CGContext, _ focus: CGPoint) {
    c.radial([hex(0xA01E4E), hex(0x5C1230), hex(0x24040F)], center: focus, radius: S * 0.78)
    for i in 0..<14 { let a = CGFloat(i) * .pi / 7 + 0.12, w: CGFloat = 0.085, R = S * 1.1
        let ray = Drawing.polygon([focus, CGPoint(x: focus.x + cos(a - w) * R, y: focus.y + sin(a - w) * R), CGPoint(x: focus.x + cos(a + w) * R, y: focus.y + sin(a + w) * R)])
        c.clipped(to: ray) { c.radial([hex(0xFFD98A, 0.42), hex(0xFFD98A, 0.05)], center: focus, radius: S * 0.75) } }
}
func shadow(_ m: CGPoint, _ w: CGFloat, _ h: CGFloat, _ color: UIColor, _ c: CGContext) {
    c.saveGState(); c.translateBy(x: m.x, y: m.y); c.scaleBy(x: w, y: h); fade([color, color.withAlphaComponent(0)], .zero, 1, c); c.restoreGState()
}

/// Oyundaki maskotu büyütüp ortalar.
func mascot(_ id: Theme.ID, _ m: CGPoint, _ scale: CGFloat, _ c: CGContext) {
    c.saveGState(); c.translateBy(x: m.x, y: m.y); c.scaleBy(x: scale, y: scale); MascotArt.draw(id, in: c); c.restoreGState()
}

// MARK: simgeler
func drawIcon(_ t: Theme, _ c: CGContext) {
    let m = CGPoint(x: S / 2, y: S / 2)
    switch t.id {
    case .nova:
        novaBack(c, m)
        beam(CGPoint(x: -60, y: S * 0.5), CGPoint(x: S + 60, y: S * 0.5), 92, hex(0xFFE3A6), c)
        beam(CGPoint(x: S * 0.5, y: -60), CGPoint(x: S * 0.5, y: S + 60), 92, hex(0xFFE3A6), c)
        star(m, 600, [hex(0xFFF3C4), hex(0xFFB53D), hex(0xFF6A3D), hex(0xE8317A)], hex(0xFFE9C2), c)
        for (x, y, r) in [(0.13, 0.2, 40), (0.87, 0.83, 46), (0.85, 0.16, 26), (0.16, 0.84, 24)] as [(CGFloat, CGFloat, CGFloat)] { sparkle(CGPoint(x: S * x, y: S * y), r, hex(0xFFF1CF), c) }
    case .jole:
        joleBack(c); cloud(CGPoint(x: S * 0.17, y: S * 0.2), 330, 0.85, c); cloud(CGPoint(x: S * 0.88, y: S * 0.3), 270, 0.75, c)
        shadow(CGPoint(x: m.x, y: S * 0.86), 330, 60, hex(0x7A2A5A, 0.5), c)
        jelly(t.palette[0], CGPoint(x: m.x, y: m.y + 10), 730, 0, c)
    case .kristal:
        kristalBack(c, m); fade([hex(0xFF6F8F, 0.6), hex(0xFF6F8F, 0)], m, S * 0.52, c)
        tile(t, 0, m, 690, 0, c)
        sparkle(CGPoint(x: S * 0.3, y: S * 0.27), 128, .white, c); sparkle(CGPoint(x: S * 0.76, y: S * 0.74), 56, hex(0xFFF0C4), c); sparkle(CGPoint(x: S * 0.84, y: S * 0.2), 40, hex(0xFFE3A0), c)
    case .aslan:
        c.radial([hex(0xC8102E), hex(0x8A0B25), hex(0x3D0410)], center: m, radius: S * 0.75)
        for x in [0.04, 0.96] as [CGFloat] { fade([hex(0xFF8A1C, 0.8), hex(0xFF3A1C, 0.25), hex(0xFF3A1C, 0)], CGPoint(x: S * x, y: S * 0.98), S * 0.48, c) }
        fade([hex(0xFFD98A, 0.45), hex(0xFFD98A, 0)], m, S * 0.55, c)
        mascot(.aslan, CGPoint(x: m.x, y: m.y + 8), 3.75, c)
    case .kartal:
        c.linear([hex(0xFFFFFF), hex(0xDCDEE5), hex(0xAEB1BC)], from: .zero, to: CGPoint(x: 0, y: S))
        c.at(m.x, m.y, angle: -0.32) { for i in stride(from: -4, to: 5, by: 2) { c.fill(UIBezierPath(rect: CGRect(x: CGFloat(i) * 170, y: -S, width: 170, height: S * 2)), UIColor.white.withAlphaComponent(0.55)) } }
        c.polygon(hex(0x8F929E), (0, S * 0.86), (S * 0.26, S * 0.7), (S * 0.5, S * 0.84), (S * 0.78, S * 0.68), (S, S * 0.82), (S, S), (0, S))
        mascot(.kartal, CGPoint(x: m.x, y: m.y + 20), 3.65, c)
    case .kanarya:
        c.linear([hex(0xFFF04A), hex(0xFFDF1A), hex(0xFFB81A)], from: .zero, to: CGPoint(x: 0, y: S))
        for i in 0..<14 { let a = CGFloat(i) * .pi / 7, w: CGFloat = 0.1, R = S * 1.1
            c.fill(Drawing.polygon([m, CGPoint(x: m.x + cos(a - w) * R, y: m.y + sin(a - w) * R), CGPoint(x: m.x + cos(a + w) * R, y: m.y + sin(a + w) * R)]), UIColor.white.withAlphaComponent(0.34)) }
        fade([UIColor.white, UIColor.white.withAlphaComponent(0.6), UIColor.white.withAlphaComponent(0)], m, S * 0.5, c)
        c.fill(UIBezierPath(rect: CGRect(x: 0, y: S * 0.86, width: S, height: S * 0.14)), hex(0x12389C))
        mascot(.kanarya, CGPoint(x: m.x, y: m.y + 10), 3.85, c)
    case .firtina:
        c.linear([hex(0x5C1030), hex(0x4A2350), hex(0x1D4A73)], from: .zero, to: CGPoint(x: 0, y: S))
        fade([hex(0x6FD0F7, 0.45), hex(0x6FD0F7, 0)], CGPoint(x: m.x, y: S * 0.42), S * 0.5, c)
        var r = Rng(s: 5)
        for _ in 0..<40 { let x = r.next() * S * 1.1, y = r.next() * S * 0.8
            c.stroke(Drawing.path { $0.move(to: CGPoint(x: x, y: y)); $0.addLine(to: CGPoint(x: x - 12, y: y + 62)) }, hex(0xCDEAFF, 0.28), width: 6) }
        c.at(m.x + 10, S * 0.6, angle: -0.05) { c.scaleBy(x: 3.7, y: 3.7); MascotArt.boat(c) }
        for (i, wave) in [(0.70, 0x74D3F2), (0.765, 0x3FB4E8), (0.85, 0x1F6FB5)].enumerated() as EnumeratedSequence<[(CGFloat, UInt32)]> {
            c.at(-20, S * wave.0) { MascotArt.water(c, width: S + 40, depth: S * 0.4, length: 430, height: 25, color: hex(wave.1), phase: CGFloat(i) * 2) } }
    }
}
let format = UIGraphicsImageRendererFormat(); format.scale = 1; format.opaque = true; format.preferredRange = .standard
for theme in Theme.all {
    let name = theme.id == .nova ? "AppIcon" : "AppIcon-\(theme.id.rawValue.prefix(1).uppercased())\(theme.id.rawValue.dropFirst())"
    let image = UIGraphicsImageRenderer(size: CGSize(width: S, height: S), format: format).image { drawIcon(theme, $0.cgContext) }
    let file = "\(CommandLine.arguments[1])/\(name).appiconset/\(name).png"
    try! image.pngData()!.write(to: URL(fileURLWithPath: file))
}
