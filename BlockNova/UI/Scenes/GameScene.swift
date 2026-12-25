// Oyun sahnesi: dokunmayı hamleye çevirir, hamlenin sonucunu canlandırır.
// Kurallar ve oyun durumu GameSession'dadır.

import SpriteKit

enum SceneLayer {
    static let board: CGFloat = 1
    static let tray: CGFloat = 10
    static let effects: CGFloat = 20
    static let popup: CGFloat = 60
    static let drag: CGFloat = 100
}

final class GameScene: SKScene {
    var onGameOver: (() -> Void)?
    /// Her geçerli hamleden sonra çağrılır.
    /// Yapılmış hamlenin tepsideki yeri ve tahtadaki köşesi.
    var onMove: ((_ slot: Int, _ origin: GridPoint) -> Void)?
    /// İlk kare ekrana çıkınca bir kez çağrılır.
    var onFirstFrame: (() -> Void)?
    private var frameCount = 0

    let session: GameSession
    private let sounds = SoundPlayer.shared

    private var theme: Theme
    private var metrics: SceneMetrics?
    private var backdrop: BackdropNode?
    private var effects: ClearEffects?
    private var boardNode: BoardNode?
    private var textures: TileTextures?
    private var pieces: [PieceNode] = []

    private var dragged: PieceNode?
    private var drag: Drag?

    private struct Drag {
        let start: CGPoint
        var location: CGPoint
        var age: TimeInterval = 0
    }

    /// Parça parmaktan bu kadar hızlı gider; uzak hücrelere kısa hareketle ulaşılır.
    private static let dragGain: CGFloat = 1.25
    private static let liftDuration: TimeInterval = 0.1
    private var lastUpdate: TimeInterval?

    private static let dealKey = "deal"
    private static let gameOverKey = "gameOver"
    private static let resetKey = "reset"

    init(session: GameSession, theme: Theme) {
        self.session = session
        self.theme = theme
        super.init(size: .zero)
        scaleMode = .resizeFill
    }

    @available(*, unavailable)
    required init?(coder aDecoder: NSCoder) { fatalError("init(coder:) desteklenmez") }

    // MARK: - Yerleşim

    /// Boyut veya güvenli alan her değiştiğinde sahne oturumdaki duruma göre yeniden kurulur.
    func updateLayout(_ newMetrics: SceneMetrics) {
        guard newMetrics != metrics, newMetrics.isUsable else { return }
        metrics = newMetrics
        rebuild()
    }

    /// Oyun sürerken tema değişebilir; tahta ve tepsi oturumdan aynen yeniden çizilir.
    func apply(_ newTheme: Theme) {
        guard newTheme != theme else { return }
        theme = newTheme
        rebuild()
    }

    private func rebuild() {
        guard let metrics else { return }
        removeAllActions()
        removeAllChildren()
        dragged = nil
        drag = nil
        HapticManager.prepare()

        let textures = TileTextures(theme: theme, tileSize: metrics.tile)
        textures.warmUp()
        let focus = theme.id == .kristal ? metrics.boardCenter : metrics.scoreCenter
        let backdrop = BackdropNode(theme: theme, size: metrics.size, focus: focus)
        let boardNode = BoardNode(metrics: metrics, textures: textures)
        boardNode.render(session.board)
        let effects = ClearEffects(theme: theme, metrics: metrics, textures: textures, board: boardNode, backdrop: backdrop)
        // Kendi katmanları ne kadar yüksek olursa olsun tahtanın ve tepsinin altında kalır.
        backdrop.zPosition = -100
        addChild(backdrop)
        if let plate = TileArt.tray(theme, size: metrics.traySize, cell: metrics.cell) {
            let tray = SKSpriteNode(texture: SKTexture(image: plate))
            tray.position = metrics.slotCenter(GameSession.traySize / 2)
            tray.zPosition = SceneLayer.board
            addChild(tray)
        }
        addChild(boardNode)
        addChild(effects.particles)
        self.textures = textures
        self.backdrop = backdrop
        self.boardNode = boardNode
        self.effects = effects

        dealPieces()
        if session.isGameOver { announceGameOver(after: 0.4) }
    }

    func restart() {
        session.restart()
        rebuild()
    }

    /// Devam edilemiyorsa false döner.
    func continueGame(paying payment: LifePayment) -> Bool {
        guard session.continueGame(paying: payment) else { return false }
        rebuild()
        HapticManager.notification(.success)
        sounds.play(.clear)
        return true
    }

    /// Tepsiyi oturumdaki parçalarla eşitler.
    private func dealPieces() {
        guard let metrics, let textures else { return }
        pieces.forEach { $0.removeFromParent() }
        pieces = session.tray.enumerated().compactMap { slot, type in
            type.map { PieceNode(slot: slot, type: $0, metrics: metrics, textures: textures) }
        }
        for piece in pieces {
            addChild(piece)
            piece.appear(after: Double(piece.slot) * 0.07)
        }
    }

    override func update(_ currentTime: TimeInterval) {
        // Uygulama arka plandan dönünce tek dev adım atılmasın.
        let step = min(0.04, currentTime - (lastUpdate ?? currentTime))
        lastUpdate = currentTime
        frameCount += 1
        if frameCount == 3 { onFirstFrame?() }
        backdrop?.advance(by: step)
        effects?.particles.advance(by: step)
        if let age = drag?.age, age < Self.liftDuration {
            drag?.age = age + step
            moveDragged()
        }
    }

    // MARK: - Sürükleme

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard dragged == nil, !session.isGameOver, !session.isPaused, let metrics, let touch = touches.first else { return }
        let location = touch.location(in: self)
        let hit = pieces.first { piece in
            let center = metrics.slotCenter(piece.slot)
            return abs(location.x - center.x) <= metrics.slotSize.width / 2
                && abs(location.y - center.y) <= metrics.slotSize.height / 2 + 12
        }
        guard let piece = hit else { return }

        dragged = piece
        drag = Drag(start: location, location: location)
        piece.beginDrag()
        HapticManager.impact(.light)
        sounds.play(.pick)
        moveDragged()
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        drag?.location = touch.location(in: self)
        moveDragged()
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let piece = dragged else { return }
        // Çok hızlı bırakılırsa yükselme bitmemiş olabilir; hedef yine parmağın gösterdiği yerdir.
        drag?.age = Self.liftDuration
        if let touch = touches.first { drag?.location = touch.location(in: self) }
        moveDragged()
        dragged = nil
        drag = nil
        boardNode?.show(.none)

        if let origin = origin(for: piece), let outcome = session.place(slot: piece.slot, at: origin) {
            pieces.removeAll { $0 === piece }
            piece.removeFromParent()
            let dropped = piece.originCellCenter(cell: metrics?.cell ?? 0)
            present(outcome, droppedAt: dropped, origin: origin)
            onMove?(piece.slot, origin)
        } else {
            HapticManager.impact(.light)
            sounds.play(.invalid)
            piece.returnHome()
        }
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        dragged?.returnHome()
        dragged = nil
        drag = nil
        boardNode?.show(.none)
    }

    private func moveDragged() {
        guard let piece = dragged, let drag, let metrics else { return }
        // Parça parmağın üstüne zıplamaz, kısa sürede yükselir.
        let progress = CGFloat(min(1, drag.age / Self.liftDuration))
        let eased = 1 - (1 - progress) * (1 - progress)
        let home = metrics.slotCenter(piece.slot)
        let lifted = drag.start.y + metrics.dragLift(for: piece.shape)
        piece.position = CGPoint(
            x: home.x + (drag.location.x - drag.start.x) * Self.dragGain,
            y: home.y + (lifted - home.y) * eased + (drag.location.y - drag.start.y) * Self.dragGain
        )
        boardNode?.show(ghost(for: piece))
    }

    private func origin(for piece: PieceNode) -> GridPoint? {
        guard let metrics else { return nil }
        return boardNode?.nearestPoint(toScenePosition: piece.originCellCenter(cell: metrics.cell))
    }

    private func ghost(for piece: PieceNode) -> BoardNode.Ghost {
        guard let origin = origin(for: piece) else { return .none }
        let points = piece.shape.cells.map { origin + $0 }
        guard points.allSatisfy(GameBoard.contains) else { return .none }
        guard session.board.canPlace(piece.shape, at: origin) else { return .blocked(points) }
        return .fits(piece.type, points, completing: session.board.linesCompleted(byPlacing: piece.shape, at: origin))
    }

    // MARK: - Hamle sonucu

    private func present(_ outcome: MoveOutcome, droppedAt dropped: CGPoint, origin: GridPoint) {
        HapticManager.impact(.medium)
        sounds.play(.place)
        if let boardNode {
            let target = boardNode.position(of: origin)
            boardNode.place(outcome.placed, from: CGVector(
                dx: dropped.x - boardNode.position.x - target.x,
                dy: dropped.y - boardNode.position.y - target.y
            ))
        }

        var settleTime = 0.1
        if !outcome.lines.isEmpty {
            presentClear(outcome)
            settleTime = effects?.duration(of: outcome) ?? settleTime
        }
        if outcome.didBreakRecord {
            sounds.play(.record)
            showBanner("YENİ REKOR!")
        }
        if outcome.didDealNewTray {
            // İki dağıtım üst üste gelirse aynı anahtar sayesinde yalnızca sonuncusu çalışır.
            run(.sequence([.wait(forDuration: 0.25), .run { [weak self] in self?.dealPieces() }]), withKey: Self.dealKey)
            settleTime = max(settleTime, 0.6)
        }
        if outcome.didResetBoard { presentReset(after: settleTime) }
        if session.isGameOver { announceGameOver(after: settleTime + 0.45) }
    }

    /// Düelloda hamle kalmayınca. Oturumdaki tahta zaten boştur; oyuncu bu sırada oynadıysa o hamle de çizilir.
    private func presentReset(after delay: TimeInterval) {
        run(.sequence([.wait(forDuration: delay), .run { [weak self] in
            guard let self, let boardNode else { return }
            HapticManager.notification(.warning)
            sounds.play(.invalid)
            boardNode.render(session.board)
            showBanner("TAHTA YENİLENDİ  −\(DuelRules.stuckPenalty)")
        }]), withKey: Self.resetKey)
    }

    private func presentClear(_ outcome: MoveOutcome) {
        HapticManager.impact(.heavy)
        sounds.play(.clear)
        // Rekorun kendi ezgisi var; ikisi birden çalmasın.
        let isBig = outcome.lines.count >= 2 || outcome.didClearBoard
        if isBig, !outcome.didBreakRecord { sounds.play(.combo) }
        if outcome.lines.count >= 3 || outcome.didClearBoard { HapticManager.notification(.success) }

        effects?.play(outcome)
        run(.sequence([.wait(forDuration: 0.3), .run { [weak self] in self?.showPraise(for: outcome) }]))
    }

    private func announceGameOver(after delay: TimeInterval) {
        let announce = SKAction.run { [weak self] in
            guard let self else { return }
            HapticManager.notification(.error)
            sounds.play(.gameOver)
            onGameOver?()
        }
        run(.sequence([.wait(forDuration: delay), announce]), withKey: Self.gameOverKey)
    }

    // MARK: - Uçan yazılar

    /// Combo yazısı ve kazanılan puan, parçanın konduğu yükseklikte çıkar.
    private func showPraise(for outcome: MoveOutcome) {
        guard let boardNode, let metrics else { return }
        let rows = outcome.placed.map { boardNode.position(of: $0.point).y }
        let height = rows.reduce(0, +) / CGFloat(max(1, rows.count))
        let limit = metrics.boardSide * 0.28
        let center = CGPoint(x: size.width / 2, y: boardNode.position.y + min(limit, max(-limit, height)))

        let word = outcome.didClearBoard ? "TERTEMİZ!" : theme.comboWord(lineCount: outcome.lines.count)
        if let word {
            let node = ComboWord.make(word, theme: theme, size: metrics.cell * 1.15, maxWidth: size.width * 0.86)
            node.position = CGPoint(x: center.x, y: center.y + metrics.cell * 0.2)
            node.zPosition = SceneLayer.popup + 1
            addChild(node)
        }

        // Çarpan, puanın neden büyüdüğünü gösterir.
        let combo = outcome.multiplier > 1 ? "KOMBO ×\(outcome.multiplier)  " : ""
        let text = "\(combo)+\(outcome.linePoints)"
        let points = floatingText(text, size: TextArt.fittedSize(
            text, theme: theme, size: metrics.cell * (word == nil ? 0.76 : 0.58), maxWidth: size.width * 0.86
        ))
        points.position = CGPoint(x: center.x, y: center.y - (word == nil ? 0 : metrics.cell * 1.15))
        points.setScale(0.4)
        addChild(points)
        // Combo yazısı varsa altında kalır, üstüne binmez.
        let rise = SKAction.moveBy(x: 0, y: metrics.cell * (word == nil ? 0.8 : 0.3), duration: ComboWord.duration)
        rise.timingMode = .easeOut
        points.run(.sequence([
            .group([
                .scale(to: 1, duration: 0.14),
                rise,
                .sequence([.wait(forDuration: ComboWord.duration - 0.3), .fadeOut(withDuration: 0.3)]),
            ]),
            .removeFromParent(),
        ]))
    }

    private func showBanner(_ text: String) {
        guard let boardNode, let metrics else { return }
        let banner = floatingText(text, size: TextArt.fittedSize(
            text, theme: theme, size: metrics.cell * 0.55, maxWidth: size.width * 0.86
        ))
        banner.position = CGPoint(x: size.width / 2, y: boardNode.position.y - metrics.boardSide / 2 - metrics.cell * 0.75)
        banner.setScale(0.4)
        addChild(banner)
        banner.run(.sequence([
            .scale(to: 1.2, duration: 0.18), .scale(to: 1, duration: 0.18),
            .wait(forDuration: 1.4), .fadeOut(withDuration: 0.35), .removeFromParent(),
        ]))
    }

    private func floatingText(_ text: String, size: CGFloat) -> SKSpriteNode {
        let style = switch theme.id {
        case .nova: TextArt.Style(fill: [.white], glow: theme.accent)
        case .jole: TextArt.Style(fill: [theme.accent], outline: .white, outlineWidth: size * 0.28)
        case .kristal: TextArt.Style(fill: [theme.ink], outline: UIColor(hex: 0x2C0514), outlineWidth: size * 0.2)
        case .aslan: TextArt.Style(fill: [theme.accent], outline: UIColor(hex: 0x5E0014), outlineWidth: size * 0.26)
        case .kartal: TextArt.Style(fill: [theme.ink], outline: .white, outlineWidth: size * 0.26)
        case .kanarya: TextArt.Style(fill: [theme.accent], outline: .white, outlineWidth: size * 0.28)
        case .firtina: TextArt.Style(fill: [theme.ink], outline: UIColor(hex: 0x5C0C26), outlineWidth: size * 0.26)
        }
        let node = SKSpriteNode(texture: TextArt.texture(text, font: theme.uiFont(size), style: style))
        node.zPosition = SceneLayer.popup
        return node
    }
}
