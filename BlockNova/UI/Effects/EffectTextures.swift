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
}
