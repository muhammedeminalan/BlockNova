// Efekt parçacıklarının dokuları. Beyaz olanlar kullanıldığı yerde renklendirilir.

import SpriteKit

final class EffectTextures {
    private(set) lazy var spark = Drawing.texture(size: CGSize(width: 32, height: 32)) { context in
        context.radial([.white, UIColor.white.withAlphaComponent(0.7), UIColor.white.withAlphaComponent(0)], center: CGPoint(x: 16, y: 16), radius: 16)
    }

    private(set) lazy var ring = Drawing.texture(size: CGSize(width: 128, height: 128)) { context in
        context.stroke(UIBezierPath(ovalIn: CGRect(x: 6, y: 6, width: 116, height: 116)), .white, width: 8)
    }

    /// Tüm tahtayı aşan şok dalgası; çok büyütüldüğü için çizgisi incedir.
    private(set) lazy var wave = Drawing.texture(size: CGSize(width: 256, height: 256)) { context in
        context.stroke(UIBezierPath(ovalIn: CGRect(x: 6, y: 6, width: 244, height: 244)), UIColor.white.withAlphaComponent(0.35), width: 9)
        context.stroke(UIBezierPath(ovalIn: CGRect(x: 6, y: 6, width: 244, height: 244)), .white, width: 3)
    }

    private(set) lazy var droplet = Drawing.texture(size: CGSize(width: 24, height: 24)) { context in
        context.fill(UIBezierPath(ovalIn: CGRect(x: 1, y: 1, width: 22, height: 22)), UIColor(white: 0.88, alpha: 1))
        context.fill(UIBezierPath(ovalIn: CGRect(x: 5, y: 4, width: 7, height: 7)), .white)
    }

    private(set) lazy var confetti = Drawing.texture(size: CGSize(width: 28, height: 14)) { context in
        context.fill(roundedRect(1, 1, 26, 12, 6), .white)
    }

    private(set) lazy var glint = Drawing.texture(size: CGSize(width: 32, height: 32)) { context in
        context.fill(Drawing.star(center: CGPoint(x: 16, y: 16), radius: 15), UIColor(hex: 0xFFF6DC))
    }

    private(set) lazy var coin = Drawing.texture(size: CGSize(width: 24, height: 24)) { context in
        let edge = UIBezierPath(ovalIn: CGRect(x: 2, y: 2, width: 20, height: 20))
        context.fill(edge, UIColor(hex: 0xF3C969))
        context.stroke(edge, UIColor(hex: 0x8D5A1D), width: 2)
        context.fill(Drawing.star(center: CGPoint(x: 12, y: 12), radius: 6), UIColor(hex: 0xFFF1C4))
    }

    // MARK: - Aslan

    /// Soldan sağa uzanan tek pençe izi.
    private(set) lazy var claw = Drawing.texture(size: CGSize(width: 400, height: 36), scale: 2) { context in
        context.fill(Drawing.path { path in
            path.move(to: CGPoint(x: 12, y: 13))
            path.addQuadCurve(to: CGPoint(x: 388, y: 22), controlPoint: CGPoint(x: 200, y: 26))
            path.addQuadCurve(to: CGPoint(x: 12, y: 13), controlPoint: CGPoint(x: 200, y: 11))
        }, UIColor(hex: 0xFFE7A8), glow: 9)
    }

    // MARK: - Kartal

    private var feathers: [UIColor: SKTexture] = [:]

    func feather(_ color: UIColor) -> SKTexture {
        if let cached = feathers[color] { return cached }
        let edge = color == UIColor(hex: 0xFFFFFF) ? MascotArt.ink.withAlphaComponent(0.6) : UIColor.white.withAlphaComponent(0.47)
        let texture = Drawing.texture(size: CGSize(width: 32, height: 64)) { context in
            context.at(16, 30) { MascotArt.feather(context, length: 28, color: color, edge: edge) }
        }
        feathers[color] = texture
        return texture
    }

    private(set) lazy var wind = Drawing.texture(size: CGSize(width: 120, height: 16)) { context in
        context.stroke(Drawing.path { path in
            path.move(to: CGPoint(x: 3, y: 12))
            path.addQuadCurve(to: CGPoint(x: 117, y: 12), controlPoint: CGPoint(x: 72, y: 0))
        }, .white, width: 3)
    }

    private(set) lazy var eagleBody = Drawing.texture(size: CGSize(width: 250, height: 260)) { context in
        context.at(125, 125) { MascotArt.flyingEagle(context) }
    }

    /// Dönme noktası dokunun ortasıdır.
    private(set) lazy var eagleWings = [-1.0, 1.0].map { side in
        Drawing.texture(size: CGSize(width: 390, height: 390), scale: 2) { context in
            context.at(195, 195) {
                MascotArt.wing(context, side: side, length: 108, colors: [MascotArt.ink, UIColor(hex: 0x26272C)], edge: UIColor.white.withAlphaComponent(0.27))
            }
        }
    }

    // MARK: - Kanarya

    private(set) lazy var birds = [UIColor(hex: 0xFFE100), UIColor(hex: 0xFFFBE0)].map { BirdArt(color: $0) }

    private(set) lazy var wing = Drawing.texture(size: CGSize(width: 16, height: 32)) { $0.oval(8, 16, 7, 15, UIColor(hex: 0xFFFBE0)) }

    private(set) lazy var streamer = Drawing.texture(size: CGSize(width: 40, height: 140)) { context in
        context.stroke(Drawing.path { path in
            path.move(to: CGPoint(x: 20, y: 6))
            for step in 1...42 {
                path.addLine(to: CGPoint(x: 20 + sin(CGFloat(step) * 0.38) * 11, y: 6 + CGFloat(step) * 3))
            }
        }, .white, width: 7)
    }

    // MARK: - Fırtına

    private(set) lazy var crest = Drawing.texture(size: CGSize(width: 150, height: 72)) { context in
        // Dalganın ucu sağdadır.
        context.fill(Drawing.path { path in
            path.move(to: CGPoint(x: 4, y: 66))
            path.addQuadCurve(to: CGPoint(x: 102, y: 20), controlPoint: CGPoint(x: 74, y: 54))
            path.addQuadCurve(to: CGPoint(x: 146, y: 28), controlPoint: CGPoint(x: 128, y: 2))
            path.addQuadCurve(to: CGPoint(x: 124, y: 42), controlPoint: CGPoint(x: 128, y: 20))
            path.addQuadCurve(to: CGPoint(x: 142, y: 66), controlPoint: CGPoint(x: 126, y: 58))
            path.close()
        }, UIColor(hex: 0x3FB4E8).withAlphaComponent(0.82))
        context.stroke(Drawing.path { path in
            path.move(to: CGPoint(x: 90, y: 34))
            path.addQuadCurve(to: CGPoint(x: 146, y: 28), controlPoint: CGPoint(x: 124, y: 0))
        }, .white, width: 5)
    }

    private(set) lazy var anchovy = Drawing.texture(size: CGSize(width: 48, height: 20)) { context in
        context.at(27, 10) { MascotArt.anchovy(context, size: 14) }
    }

    /// Yukarıdan inen, çatallı şimşekler.
    private(set) lazy var bolts = (0..<3).map { _ in
        Drawing.texture(size: CGSize(width: 220, height: 460), scale: 2) { context in
            var points = [CGPoint(x: 110, y: 0)]
            while let last = points.last, last.y < 430 {
                points.append(CGPoint(x: min(190, max(30, last.x + .random(in: -26...26))), y: last.y + 34))
            }
            let bolt = Drawing.path { path in
                path.move(to: points[0])
                points.dropFirst().forEach(path.addLine)
                path.move(to: points[5])
                path.addLine(to: CGPoint(x: points[5].x + 30, y: points[5].y + 36))
                path.addLine(to: CGPoint(x: points[5].x + 24, y: points[5].y + 66))
            }
            context.stroke(bolt, UIColor(hex: 0x6FD0F7).withAlphaComponent(0.4), width: 14)
            context.stroke(bolt, .white, width: 5)
        }
    }
}
