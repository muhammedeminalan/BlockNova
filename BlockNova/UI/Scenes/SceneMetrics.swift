// Sahne ölçüleri. Ekran boyutu değişince yeni bir değer üretilir; global durum tutulmaz.

import SwiftUI

struct SceneMetrics: Equatable {
    /// Skor göstergesinin (InGameHUDView) kapladığı yükseklik.
    static let hudHeight: CGFloat = 118

    /// Güvenli alan dahil tüm ekran.
    let size: CGSize
    let insets: UIEdgeInsets

    private var safeHeight: CGFloat { max(0, size.height - insets.top - insets.bottom) }
    private var headerHeight: CGFloat { max(Self.hudHeight, size.height * 0.14) }
    private var trayHeight: CGFloat { size.height * 0.20 }

    var isUsable: Bool { boardSide > 80 }

    var boardSide: CGFloat {
        min(size.width * 0.92, (safeHeight - headerHeight - trayHeight) * 0.96, 640)
    }

    var cell: CGFloat { boardSide / CGFloat(GameBoard.size) }
    var tile: CGFloat { cell * 0.97 }

    /// Skor yazısının sahnedeki yeri; kıvılcımlar buraya uçar.
    var scoreCenter: CGPoint { CGPoint(x: size.width / 2, y: size.height - insets.top - 73) }

    var boardCenter: CGPoint {
        let free = safeHeight - headerHeight - trayHeight
        return CGPoint(x: size.width / 2, y: insets.bottom + trayHeight + free / 2)
    }

    var slotSize: CGSize {
        CGSize(width: boardSide / CGFloat(GameSession.traySize), height: trayHeight * 0.78)
    }

    /// Tepsi plakası; tahtanın çerçevesiyle aynı genişliktedir.
    var traySize: CGSize { CGSize(width: boardSide + cell * 20 / 44, height: trayHeight * 0.9) }

    func slotCenter(_ index: Int) -> CGPoint {
        let offset = CGFloat(index) - CGFloat(GameSession.traySize - 1) / 2
        return CGPoint(x: size.width / 2 + offset * slotSize.width, y: insets.bottom + trayHeight / 2)
    }

    /// Parça tepside, slotuna taşmadan sığacak kadar küçülür.
    func trayScale(for shape: BlockShape) -> CGFloat {
        let fitWidth = slotSize.width * 0.88 / (CGFloat(shape.colSpan) * cell)
        let fitHeight = slotSize.height * 0.88 / (CGFloat(shape.rowSpan) * cell)
        return min(fitWidth, fitHeight, 0.82)
    }

    /// Parmak parçayı kapatmasın diye parça bu kadar yukarıda taşınır.
    func dragLift(for shape: BlockShape) -> CGFloat {
        cell * max(2.2, CGFloat(shape.rowSpan) / 2 + 1)
    }
}

extension SceneMetrics {
    /// Sahne güvenli alanın dışına da taşar; ölçü tüm ekrandır.
    init(_ proxy: GeometryProxy) {
        let insets = proxy.safeAreaInsets
        self.init(
            size: CGSize(
                width: proxy.size.width + insets.leading + insets.trailing,
                height: proxy.size.height + insets.top + insets.bottom
            ),
            insets: UIEdgeInsets(top: insets.top, left: insets.leading, bottom: insets.bottom, right: insets.trailing)
        )
    }
}
