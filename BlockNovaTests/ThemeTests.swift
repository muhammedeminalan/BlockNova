import Foundation
import Testing
import UIKit
@testable import BlockNova

struct ThemeTests {
    let defaults = UserDefaults.isolated()

    @Test func novaIsTheDefault() {
        #expect(SettingsManager(defaults: defaults).theme == .nova)
    }

    @Test(arguments: Theme.ID.allCases)
    func choiceSurvivesRelaunch(id: Theme.ID) {
        SettingsManager(defaults: defaults).theme = Theme.with(id)
        #expect(SettingsManager(defaults: defaults).theme.id == id)
    }

    @Test func unknownThemeFallsBackToNova() {
        defaults.set("kaldirilmis-tema", forKey: SettingsManager.themeKey)
        #expect(SettingsManager(defaults: defaults).theme == .nova)
    }

    /// Eksik renk, oyun sırasında dizi taşması demektir.
    @Test(arguments: Theme.ID.allCases)
    func everyShapeHasAColor(id: Theme.ID) {
        let theme = Theme.with(id)
        for type in BlockShapeType.allCases {
            #expect(theme.palette.indices.contains(Theme.colorIndex(for: type)))
        }
    }

    /// Blok, boş hücreden ve tepsiden kolayca ayrılmalı. İki renkli blokta renklerden birinin ayrılması yeter.
    @Test(arguments: [Theme.aslan, .kartal, .kanarya, .firtina])
    func tilesStandOutFromTheGround(theme: Theme) {
        #expect(!theme.ground.isEmpty)
        for index in theme.palette.indices {
            let colors = [theme.palette[index], theme.secondColor(index)].compactMap(\.self)
            let distance = colors.map { color in theme.ground.map { color.labDistance(to: $0) }.min() ?? 0 }.max() ?? 0
            #expect(distance > 35, "\(theme.name) \(index): \(distance)")
        }
    }

    /// Adı yanlış yazılan yazı tipi sessizce sistem yazısına döner; Türkçe harfi olmayan da karışık görünür.
    @Test(arguments: Theme.ID.allCases)
    func fontsCoverTurkish(id: Theme.ID) {
        let theme = Theme.with(id)
        let letters = Array("ŞĞİıÇÖÜşğçöü0123456789×+!.".utf16)
        for weight in [Theme.TextWeight.display, .body] {
            let font = theme.uiFont(20, weight)
            var glyphs = [CGGlyph](repeating: 0, count: letters.count)
            #expect(CTFontGetGlyphsForCharacters(font as CTFont, letters, &glyphs, letters.count))
            if [.aslan, .kanarya, .firtina].contains(id) { #expect(!font.fontName.hasPrefix("."), "\(font.fontName)") }
        }
    }

    /// Eksik dosya sessizce geçer; oyunda fark edilmesi zordur.
    @Test(arguments: Theme.ID.allCases)
    func everySoundIsBundled(id: Theme.ID) {
        let theme = Theme.with(id)
        #expect(SoundPlayer.musicURL(theme: theme) != nil)
        for effect in SoundPlayer.Effect.allCases {
            #expect(SoundPlayer.url(effect, theme: theme) != nil, "\(effect)")
        }
    }

    /// Pakette olmayan simge adı, değişikliği sessizce başarısız yapar.
    @Test func everyThemeIconIsBundled() throws {
        let icons = try #require(Bundle.main.infoDictionary?["CFBundleIcons"] as? [String: Any])
        let alternates = try #require(icons["CFBundleAlternateIcons"] as? [String: Any])
        #expect(icons["CFBundlePrimaryIcon"] != nil)
        #expect(Set(alternates.keys) == Set(Theme.all.compactMap(AppIcon.alternateName)))
    }

    @Test func comboWordsStartAtTwoLines() {
        for theme in Theme.all {
            #expect(theme.comboWord(lineCount: 1) == nil)
            #expect(theme.comboWord(lineCount: 2) == theme.comboWords.first)
            #expect(theme.comboWord(lineCount: 9) == theme.comboWords.last)
        }
    }

    /// Tema değişince oyun sıfırlanmamalı.
    @Test func changingThemeKeepsTheGame() {
        let session = GameSession(
            saves: GameSaveStore(defaults: defaults),
            highScores: HighScoreStore(defaults: defaults, cloud: nil)
        )
        let scene = GameScene(session: session, theme: .nova)
        scene.updateLayout(SceneMetrics(size: CGSize(width: 390, height: 844), insets: .zero))
        let board = session.board, tray = session.tray, score = session.score

        for theme in Theme.all.reversed() { scene.apply(theme) }

        #expect(session.board == board)
        #expect(session.tray == tray)
        #expect(session.score == score)
    }
}

private extension UIColor {
    /// CIE76: gözün gördüğü renk farkı. 0 aynı renk; 10'un altı yan yana zor ayrılır.
    func labDistance(to other: UIColor) -> CGFloat {
        zip(lab, other.lab).map { ($0 - $1) * ($0 - $1) }.reduce(0, +).squareRoot()
    }

    private var lab: [CGFloat] {
        let space = CGColorSpace(name: CGColorSpace.genericLab)
        return space.flatMap { cgColor.converted(to: $0, intent: .relativeColorimetric, options: nil)?.components }
            .map { Array($0.prefix(3)) } ?? []
    }
}
