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

    /// Eksik dosya sessizce geçer; oyunda fark edilmesi zordur.
    @Test(arguments: Theme.ID.allCases)
    func everySoundIsBundled(id: Theme.ID) {
        let theme = Theme.with(id)
        #expect(SoundPlayer.musicURL(theme: theme) != nil)
        for effect in SoundPlayer.Effect.allCases {
            #expect(SoundPlayer.url(effect, theme: theme) != nil, "\(effect)")
        }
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

        for theme in [Theme.jole, .kristal, .nova] { scene.apply(theme) }

        #expect(session.board == board)
        #expect(session.tray == tray)
        #expect(session.score == score)
    }
}
