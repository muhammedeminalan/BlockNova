// Combo yazıları, puanlar ve rekor yazısı: harfler yol olarak çizilir, böylece kontur ve geçiş renk alabilir.

import CoreText
import SpriteKit

enum TextArt {
    struct Style {
        var fill: [UIColor]
        var outline: UIColor?
        var outlineWidth: CGFloat = 0
        /// Konturun da dışında kalan ikinci çizgi.
        var rim: UIColor?
        var rimWidth: CGFloat = 0
        var glow: UIColor?

        /// Üst üste konunca yazının bütününü veren, aynı boyda üç katman.
        var rimLayer: Style { Style(fill: [], outlineWidth: outlineWidth, rim: rim, rimWidth: rimWidth) }
        var outlineLayer: Style { Style(fill: [], outline: outline, outlineWidth: outlineWidth, rimWidth: rimWidth) }
        var fillLayer: Style { Style(fill: fill, outlineWidth: outlineWidth, rimWidth: rimWidth) }
    }

    static func width(_ text: String, font: UIFont) -> CGFloat {
        (text as NSString).size(withAttributes: [.font: font]).width
    }

    /// Yazı en fazla `maxWidth` olacak şekilde küçülür.
    static func fittedSize(_ text: String, theme: Theme, size: CGFloat, maxWidth: CGFloat) -> CGFloat {
        size * min(1, maxWidth / max(1, width(text, font: theme.uiFont(size))))
    }

    static func texture(_ text: String, font: UIFont, style: Style) -> SKTexture {
        let glyphs = path(text, font: font)
        let padding = max(style.outlineWidth, style.rimWidth, style.glow == nil ? 0 : font.pointSize * 0.5) + 2
        let size = CGSize(width: width(text, font: font) + padding * 2, height: font.lineHeight + padding * 2)
        return Drawing.texture(size: size) { context in
            // Harf yolları y yukarı, tuval y aşağı.
            var flip = CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: padding, ty: padding + font.ascender)
            guard let letters = glyphs.copy(using: &flip) else { return }
            let shape = UIBezierPath(cgPath: letters)
            if let glow = style.glow {
                context.fill(shape, glow, glow: font.pointSize * 0.45)
            }
            if let rim = style.rim { context.stroke(shape, rim, width: style.rimWidth) }
            if let outline = style.outline { context.stroke(shape, outline, width: style.outlineWidth) }
            guard !style.fill.isEmpty else { return }
            context.clipped(to: shape) {
                let box = letters.boundingBox
                let colors = style.fill.count == 1 ? [style.fill[0], style.fill[0]] : style.fill
                context.linear(colors, from: CGPoint(x: 0, y: box.minY), to: CGPoint(x: 0, y: box.maxY))
            }
        }
    }

    private static func path(_ text: String, font: UIFont) -> CGPath {
        let line = CTLineCreateWithAttributedString(NSAttributedString(string: text, attributes: [.font: font]))
        let path = CGMutablePath()
        for run in CTLineGetGlyphRuns(line) as? [CTRun] ?? [] {
            let count = CTRunGetGlyphCount(run)
            var glyphs = [CGGlyph](repeating: 0, count: count)
            var positions = [CGPoint](repeating: .zero, count: count)
            CTRunGetGlyphs(run, CFRange(), &glyphs)
            CTRunGetPositions(run, CFRange(), &positions)
            // Sistem bir harfi başka yazı tipinden tamamlamış olabilir.
            let attributes = CTRunGetAttributes(run) as NSDictionary
            let runFont = (attributes[kCTFontAttributeName] as? UIFont) ?? font
            for (glyph, position) in zip(glyphs, positions) {
                guard let outline = CTFontCreatePathForGlyph(runFont as CTFont, glyph, nil) else { continue }
                path.addPath(outline, transform: CGAffineTransform(translationX: position.x, y: position.y))
            }
        }
        return path
    }
}
