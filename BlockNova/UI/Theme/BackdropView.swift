// Menülerin hareketli arka planı. `hero` verilirse o alana ana ekran canlandırması konur.

import SpriteKit
import SwiftUI

struct BackdropView: View {
    let theme: Theme
    var hero: CGRect?

    @State private var scene = BackdropScene()
    @State private var isReady = false

    var body: some View {
        SpriteView(scene: scene, preferredFramesPerSecond: 60)
            .overlay { if !isReady { ThemeGradient(theme: theme) } }
            .ignoresSafeArea()
            .accessibilityHidden(true)
            .onChange(of: theme, initial: true) {
                scene.onFirstFrame = { isReady = true }
                scene.configure(theme: theme, hero: hero)
            }
            .onChange(of: hero, initial: true) { scene.configure(theme: theme, hero: hero) }
    }
}

/// Sahne ilk karesini çizene kadar üstünde bu durur; yoksa SpriteKit bir an gri ekran gösterir.
struct ThemeGradient: View {
    let theme: Theme

    var body: some View {
        LinearGradient(colors: theme.background.map { Color(uiColor: $0) }, startPoint: .top, endPoint: .bottom)
            .ignoresSafeArea()
    }
}

private final class BackdropScene: SKScene {
    private var theme: Theme?
    private var hero: CGRect?
    private var backdrop: BackdropNode?
    private var heroNode: HeroNode?
    private var lastUpdate: TimeInterval?
    private var frameCount = 0
    var onFirstFrame: (() -> Void)?

    override init() {
        super.init(size: .zero)
        scaleMode = .resizeFill
        isUserInteractionEnabled = false
    }

    @available(*, unavailable)
    required init?(coder aDecoder: NSCoder) { fatalError("init(coder:) desteklenmez") }

    func configure(theme newTheme: Theme, hero newHero: CGRect?) {
        let themeChanged = newTheme != theme
        guard themeChanged || newHero != hero else { return }
        theme = newTheme
        hero = newHero
        if themeChanged { rebuild() } else { placeHero() }
    }

    override func didChangeSize(_ oldSize: CGSize) {
        super.didChangeSize(oldSize)
        if size != oldSize { rebuild() }
    }

    override func update(_ currentTime: TimeInterval) {
        let step = min(0.04, currentTime - (lastUpdate ?? currentTime))
        lastUpdate = currentTime
        frameCount += 1
        if frameCount == 3 { onFirstFrame?() }
        backdrop?.advance(by: step)
        heroNode?.advance(by: step)
    }

    private func rebuild() {
        guard let theme, size.width > 1, size.height > 1 else { return }
        removeAllChildren()
        heroNode = nil
        let backdrop = BackdropNode(theme: theme, size: size, focus: CGPoint(x: size.width / 2, y: size.height * 0.85))
        addChild(backdrop)
        self.backdrop = backdrop
        placeHero()
    }

    private func placeHero() {
        guard let theme, let hero, hero.width > 1, hero.height > 1 else {
            heroNode?.removeFromParent()
            heroNode = nil
            return
        }
        let node = heroNode ?? HeroNode(theme: theme)
        if node.parent == nil {
            node.zPosition = 5
            addChild(node)
            heroNode = node
        }
        node.position = CGPoint(x: hero.midX, y: size.height - hero.midY)
        node.setScale(min(hero.width / HeroNode.designSize.width, hero.height / HeroNode.designSize.height, 1.3))
    }
}
