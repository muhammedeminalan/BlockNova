// Core Graphics kısayolları. Koordinatlar UIKit'teki gibidir: y aşağı doğru artar.

import SpriteKit

nonisolated enum Drawing {
    static func image(size: CGSize, scale: CGFloat? = nil, _ body: (CGContext) -> Void) -> UIImage {
        let format = UIGraphicsImageRendererFormat.preferred()
        if let scale { format.scale = scale }
        return UIGraphicsImageRenderer(size: size, format: format).image { body($0.cgContext) }
    }

    static func texture(size: CGSize, scale: CGFloat? = nil, _ body: (CGContext) -> Void) -> SKTexture {
        SKTexture(image: image(size: size, scale: scale, body))
    }

    static func star(center: CGPoint, radius: CGFloat) -> UIBezierPath {
        polygon((0..<8).map { index in
            let angle = CGFloat(index) * .pi / 4
            let reach = index.isMultiple(of: 2) ? radius : radius * 0.2
            return CGPoint(x: center.x + cos(angle) * reach, y: center.y + sin(angle) * reach)
        })
    }

    static func path(_ build: (UIBezierPath) -> Void) -> UIBezierPath {
        let path = UIBezierPath()
        build(path)
        return path
    }

    static func polygon(_ points: [CGPoint]) -> UIBezierPath {
        let path = UIBezierPath()
        for (index, point) in points.enumerated() {
            if index == 0 { path.move(to: point) } else { path.addLine(to: point) }
        }
        path.close()
        return path
    }
}

nonisolated extension CGContext {
    private func gradient(_ colors: [UIColor]) -> CGGradient? {
        CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: colors.map(\.cgColor) as CFArray, locations: nil)
    }

    func linear(_ colors: [UIColor], from start: CGPoint, to end: CGPoint) {
        guard let gradient = gradient(colors) else { return }
        drawLinearGradient(gradient, start: start, end: end, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
    }

    func radial(_ colors: [UIColor], center: CGPoint, radius: CGFloat) {
        guard let gradient = gradient(colors) else { return }
        drawRadialGradient(gradient, startCenter: center, startRadius: 0, endCenter: center, endRadius: radius, options: [.drawsAfterEndLocation])
    }

    func clipped(to path: UIBezierPath, _ body: () -> Void) {
        saveGState()
        addPath(path.cgPath)
        clip()
        body()
        restoreGState()
    }

    /// Merkezi (x, y) olan elips.
    func oval(_ x: CGFloat, _ y: CGFloat, _ a: CGFloat, _ b: CGFloat, _ color: UIColor, angle: CGFloat = 0) {
        at(x, y, angle: angle) { fill(UIBezierPath(ovalIn: CGRect(x: -a, y: -b, width: a * 2, height: b * 2)), color) }
    }

    func dot(_ x: CGFloat, _ y: CGFloat, _ radius: CGFloat, _ color: UIColor) { oval(x, y, radius, radius, color) }

    func polygon(_ color: UIColor, _ points: (CGFloat, CGFloat)...) {
        fill(Drawing.polygon(points.map { CGPoint(x: $0.0, y: $0.1) }), color)
    }

    /// Başlangıç noktasını taşıyıp döndürerek çizer.
    func at(_ x: CGFloat, _ y: CGFloat, angle: CGFloat = 0, _ body: () -> Void) {
        saveGState()
        translateBy(x: x, y: y)
        rotate(by: angle)
        body()
        restoreGState()
    }

    func fill(_ path: UIBezierPath, _ color: UIColor, glow: CGFloat = 0) {
        saveGState()
        if glow > 0 { setShadow(offset: .zero, blur: glow, color: color.cgColor) }
        setFillColor(color.cgColor)
        addPath(path.cgPath)
        fillPath()
        restoreGState()
    }

    func stroke(_ path: UIBezierPath, _ color: UIColor, width: CGFloat) {
        saveGState()
        setStrokeColor(color.cgColor)
        setLineWidth(width)
        setLineJoin(.round)
        setLineCap(.round)
        addPath(path.cgPath)
        strokePath()
        restoreGState()
    }
}

/// UIBezierPath(roundedRect:) yarıçap kenarın üçte birini geçince şekli daireye çevirir; CGPath çevirmez.
nonisolated func roundedRect(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat, _ radius: CGFloat) -> UIBezierPath {
    let corner = min(radius, width / 2, height / 2)
    return UIBezierPath(cgPath: CGPath(
        roundedRect: CGRect(x: x, y: y, width: width, height: height), cornerWidth: corner, cornerHeight: corner, transform: nil
    ))
}
