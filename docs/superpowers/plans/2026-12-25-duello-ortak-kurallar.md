# Düello ortak kuralları: uygulama planı (1. aşama)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Amaç:** Swift, Kotlin ve Go düello kuralları aynı hamlelere aynı puanı versin ve bu her değişiklikte CI'da kanıtlansın.

**Yaklaşım:** Canlıdaki Swift kodu `contracts/duel/v1` altına örnek oyunlar yazar. Go ve Kotlin testleri aynı
dosyaları okur ve her hamleden sonra skoru, seriyi, tahtayı ve tepsiyi karşılaştırır. Ağ kodu bu aşamada yoktur.

**Araçlar:** Swift Testing, Kotlin + kotlinx.serialization. Go tarafı ayrı repodadır.

**Tasarım:** [2026-12-25-duello-sunucusu-design.md](../specs/2026-12-25-duello-sunucusu-design.md)

## Durum (2026-12-25)

- **Sunucu tarafı yazıldı:** `~/software/go-projects/blocknova-server`. Kurallar, testler, README, mimari, `CLAUDE.md`,
  skill'ler, agent'lar, scriptler ve CI. Commit atılmadı, GitHub'a gönderilmedi.
- **Bu plandaki Swift ve Kotlin kodu geçici bir kopyada denendi:** 46 oyunun hepsi üç dilde aynı. BlockNova'ya henüz işlenmedi.

## Genel kurallar

- Dal: `main`'den açılan `feature/duello-kurallari`.
- iOS uygulama kodu (`BlockNova/`) değişmez; yalnızca test eklenir. `DuelRules.version` 1 kalır.
- Tek kişilik Android oyunu aynı davranır; mevcut testler değişmeden geçer.
- Tahta 16 haneli onaltılık metindir, bit sırası `satır * 8 + sütun`.
- `deneme.swift`, `fastlane/`, `tanitim/`, `Gemfile*`, `docs/design/logos/`, `docs/design/takim-temalari.html` commit'e girmez.
- **Sıra:** önce BlockNova `main`'e girer, sonra sunucu reposu GitHub'a gönderilir. Tersinde sunucunun CI'ı örnekleri bulamaz.

## Dosyalar

| Dosya | İş |
|---|---|
| `BlockNovaTests/DuelContractTests.swift` | Örnekleri üretir; sonra Swift'in onlardan sapmadığını denetler |
| `contracts/duel/v1/games.json`, `sequence.json` | Ortak örnekler. Elle düzenlenmez |
| `android/game/.../PieceSource.kt`, `StuckRule.kt`, `GameSession.kt` | Kotlin'de eksik düello kuralları |
| `.github/workflows/android-ci.yml` | Örnekler değişince Android testleri de çalışsın |

---

## Görev 1: Örnekleri Swift'ten üret

**Dosyalar:** Oluştur: `BlockNovaTests/DuelContractTests.swift`, `contracts/duel/v1/games.json`, `contracts/duel/v1/sequence.json`

**Üretir:** `games.json` = `[{name, pieces: [[ad × 3]], moves: [{slot, row, col, valid, score, streak, board, tray}]}]`;
`sequence.json` = `[{seed, sets}]`, `seed` 16 haneli onaltılık metindir.

- [ ] **1. Testi yaz.** Xcode klasörü kendisi görür, proje dosyası değişmez.

```swift
// contracts/duel/v1 örnekleri. Kaynak bu Swift kodudur; Go ve Kotlin testleri aynı dosyaları okur.
// Yeniden yazmak için ortam değişkeni: TEST_RUNNER_RECORD_CONTRACTS=1 (yalnızca kurallar bilerek değişince).

import Foundation
import Testing
@testable import BlockNova

struct DuelContractTests {
    nonisolated struct Move: Codable {
        let slot, row, col: Int
        let valid: Bool
        let score, streak: Int
        let board: String
        let tray: [String?]
    }

    nonisolated struct Game: Codable {
        let name: String
        let pieces: [[String]]
        let moves: [Move]
    }

    nonisolated struct Sequence: Codable {
        let seed: String
        let sets: [[String]]
    }

    /// Verilen üçlüleri sırayla dağıtır, bitince başa döner.
    private struct ListPieces: PieceSource {
        let sets: [[BlockShapeType]]
        var dealt = 0

        mutating func reset() { dealt = 0 }
        mutating func nextSet(for board: GameBoard, streak: Int) -> [BlockShapeType] {
            defer { dealt += 1 }
            return sets[dealt % sets.count]
        }
    }

    private typealias Step = (slot: Int, row: Int, col: Int)

    private static func session(_ sets: [[BlockShapeType]]) -> GameSession {
        GameSession(
            saves: nil, highScores: nil, pieces: ListPieces(sets: sets),
            stuckRule: .clearBoard(penalty: DuelRules.stuckPenalty)
        )
    }

    private static func play(_ step: Step, in session: GameSession) -> Move {
        let valid = session.place(slot: step.slot, at: GridPoint(step.row, step.col)) != nil
        return Move(
            slot: step.slot, row: step.row, col: step.col, valid: valid,
            score: session.score, streak: session.streak,
            board: hex(BoardMask(session.board).bits), tray: session.tray.map { $0?.rawValue }
        )
    }

    private static func hex(_ value: UInt64) -> String {
        let digits = String(value, radix: 16)
        return String(repeating: "0", count: 16 - digits.count) + digits
    }

    private static func scripted(_ name: String, _ sets: [[BlockShapeType]], _ steps: [Step]) -> Game {
        let session = session(sets)
        return Game(name: name, pieces: sets.map { $0.map(\.rawValue) }, moves: steps.map { play($0, in: session) })
    }

    /// Çoğunlukla çizgi kıran, bazen rastgele, bazen geçersiz oynayan oyuncu.
    private static func random(seed: UInt64) -> Game {
        var generator = SeededGenerator(state: seed)
        var sequence = SharedPieceSequence(seed: seed)
        let sets = (0..<40).map { _ in sequence.nextSet(for: GameBoard(), streak: 0) }
        let session = session(sets)
        let moves = (0..<80).map { _ in
            let roll = generator.next() % 10
            if roll == 0 {
                let step = (Int(generator.next() % 4), Int(generator.next() % 10) - 1, Int(generator.next() % 10) - 1)
                return play(step, in: session)
            }
            var options: [(step: Step, lines: Int)] = []
            for (slot, type) in session.tray.enumerated() {
                guard let shape = type?.shape else { continue }
                for origin in GameBoard.allPoints where session.board.canPlace(shape, at: origin) {
                    let lines = session.board.linesCompleted(byPlacing: shape, at: origin).count
                    options.append(((slot, origin.row, origin.col), lines))
                }
            }
            let most = roll < 7 ? options.map(\.lines).max() ?? 0 : 0
            let best = options.filter { $0.lines >= most }
            return play(best[Int(generator.next() % UInt64(best.count))].step, in: session)
        }
        return Game(name: "random-\(seed)", pieces: sets.map { $0.map(\.rawValue) }, moves: moves)
    }

    private static let games: [Game] = [
        scripted("cross", [[.horizontal4, .horizontal3, .vertical4], [.vertical3, .single, .single]],
                 [(0, 0, 0), (1, 0, 4), (2, 1, 7), (0, 5, 7), (1, 0, 7)]),
        scripted("multiplier-limit", [[.horizontal4, .horizontal4, .horizontal4]],
                 (0..<20).map { ($0 % 3, 0, $0 % 2 * 4) }),
        scripted("streak-break",
                 [[.horizontal4, .horizontal4, .single], [.single, .single, .horizontal4], [.horizontal4, .single, .single]],
                 [(0, 0, 0), (1, 0, 4), (2, 5, 0), (0, 5, 2), (1, 5, 4), (2, 0, 0), (0, 0, 4)]),
        scripted("stuck-penalty",
                 [[.horizontal4, .horizontal4, .square4x4], [.square4x4, .square4x4, .square3x3]],
                 [(0, 0, 0), (1, 0, 4), (2, 2, 2)]),
        scripted("stuck-at-zero", [[.square4x4, .square4x4, .square3x3]], [(0, 2, 2)]),
        scripted("invalid", [[.single, .horizontal5, .single]],
                 [(0, 0, 0), (0, 1, 1), (2, 0, 0), (1, 0, 4), (1, -1, 0), (1, 0, 8), (3, 0, 0), (-1, 0, 0)]),
    ] + (1...40).map { random(seed: $0) }

    private static let sequences: [Sequence] = [0, 2026, UInt64.max].map { seed in
        var source = SharedPieceSequence(seed: seed)
        return Sequence(seed: hex(seed), sets: (0..<120).map { _ in
            source.nextSet(for: GameBoard(), streak: 0).map(\.rawValue)
        })
    }

    private static let folder = URL(filePath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().appending(path: "contracts/duel/v1")

    private func check(_ value: some Encodable, _ file: String) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        let data = try encoder.encode(value)
        let url = Self.folder.appending(path: file)
        if ProcessInfo.processInfo.environment["RECORD_CONTRACTS"] != nil {
            try FileManager.default.createDirectory(at: Self.folder, withIntermediateDirectories: true)
            try data.write(to: url)
        }
        #expect(try Data(contentsOf: url) == data, "\(file) kurallarla uyuşmuyor")
    }

    @Test func gamesMatchTheContract() throws { try check(Self.games, "games.json") }
    @Test func sequencesMatchTheContract() throws { try check(Self.sequences, "sequence.json") }

    /// Skorlar elle hesaplandı: örnekler hatalı bir kuralı "doğru" diye dondurmasın.
    @Test func scriptedGamesHaveTheExpectedScores() {
        let scores = Dictionary(uniqueKeysWithValues: Self.games.map { ($0.name, $0.moves.last?.score) })
        #expect(scores["cross"] == 1375)
        #expect(scores["multiplier-limit"] == 15600)
        #expect(scores["streak-break"] == 1295)
        #expect(scores["stuck-penalty"] == 970)
        #expect(scores["stuck-at-zero"] == 0)
        #expect(scores["invalid"] == 5)
    }

    /// Rastgele oyunlar sıkışmayı ve uzun seriyi de içermeli; yoksa az şey kanıtlarlar.
    @Test func randomGamesCoverTheHardCases() {
        let moves = Self.games.filter { $0.name.hasPrefix("random") }.flatMap(\.moves)
        #expect(moves.contains { !$0.valid })
        #expect(moves.contains { $0.streak >= 3 })
        #expect(moves.contains { $0.valid && $0.board == Self.hex(0) })
    }
}
```

- [ ] **2. Dosyalar yokken kırmızı olduğunu gör**

```bash
xcodebuild -project BlockNova.xcodeproj -scheme BlockNova -destination 'platform=iOS Simulator,name=iPhone 17e' -only-testing:BlockNovaTests/DuelContractTests CODE_SIGNING_ALLOWED=NO test
```

Beklenen: `gamesMatchTheContract` ve `sequencesMatchTheContract` "no such file" ile kalır, diğer ikisi geçer.

- [ ] **3. Örnekleri yaz, sonra kayıtsız yeniden çalıştır**

```bash
TEST_RUNNER_RECORD_CONTRACTS=1 xcodebuild -project BlockNova.xcodeproj -scheme BlockNova -destination 'platform=iOS Simulator,name=iPhone 17e' -only-testing:BlockNovaTests/DuelContractTests CODE_SIGNING_ALLOWED=NO test
```

Sonra 2. adımdaki komut. Beklenen: dört test de geçer.

- [ ] **4. Testin gerçekten yakaladığını dene.** `ScoreRules.boardClearBonus`'u geçici olarak 999 yap, testin kaldığını gör, geri al.
- [ ] **5. Commit:** `test: düello kurallarının ortak örneklerini üret` (`contracts/` ve test dosyası)

---

## Görev 2: Kotlin'de düello kuralları

**Dosyalar:** `android/game/src/main/kotlin/com/eminalan/blocknova/game/` altında
oluştur: `PieceSource.kt`, `StuckRule.kt`; değiştir: `ShapeDispenser.kt`, `GameSession.kt`. Test: `DuelContractTest.kt`. Değiştir: `android/game/build.gradle.kts`.

**Üretir** (5. aşamadaki düello ekranı kullanır): `interface PieceSource`, `class ListPieces(sets)`, `StuckRule.ClearBoard(penalty)`,
`GameSession(saves = null, highScores = null, pieces, stuckRule)`, `GameSession.isPaused`, `MoveOutcome.didResetBoard`.

- [ ] **1. Testi yaz:** `android/game/src/test/kotlin/com/eminalan/blocknova/game/DuelContractTest.kt`

```kotlin
// Kotlin kuralları iOS ve sunucuyla aynı mı? Örnekleri DuelContractTests.swift üretir.

package com.eminalan.blocknova.game

import kotlinx.serialization.Serializable
import kotlinx.serialization.json.Json
import java.io.File
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNotNull
import kotlin.test.assertNull
import kotlin.test.assertTrue

class DuelContractTest {
    @Serializable
    private data class Move(
        val slot: Int, val row: Int, val col: Int, val valid: Boolean,
        val score: Int, val streak: Int, val board: String, val tray: List<String?>,
    )

    @Serializable
    private data class Game(val name: String, val pieces: List<List<String>>, val moves: List<Move>)

    private fun duel(sets: List<List<BlockShapeType>>) =
        GameSession(pieces = ListPieces(sets), stuckRule = StuckRule.ClearBoard(penalty = 250))

    @Test
    fun gamesMatchTheContract() {
        val file = File(System.getProperty("contracts"), "games.json")
        val games = Json.decodeFromString<List<Game>>(file.readText())
        assertTrue(games.isNotEmpty())
        for (game in games) {
            val session = duel(game.pieces.map { set -> set.map(BlockShapeType::valueOf) })
            game.moves.forEachIndexed { index, move ->
                val valid = session.place(move.slot, GridPoint(move.row, move.col)) != null
                val board = BoardMask.of(session.board).bits.toULong().toString(16).padStart(16, '0')
                val actual = move.copy(
                    valid = valid, score = session.score, streak = session.streak,
                    board = board, tray = session.tray.map { it?.name },
                )
                assertEquals(move, actual, "${game.name}, hamle $index")
            }
        }
    }

    @Test
    fun stuckBoardIsReportedToTheScene() {
        val session = duel(listOf(listOf(BlockShapeType.square4x4, BlockShapeType.square4x4, BlockShapeType.square3x3)))
        assertTrue(assertNotNull(session.place(0, GridPoint(2, 2))).didResetBoard)
        assertEquals(false, session.isGameOver)
    }

    @Test
    fun pausedSessionIgnoresMoves() {
        val session = duel(listOf(List(3) { BlockShapeType.single }))
        session.isPaused = true
        assertNull(session.place(0, GridPoint(0, 0)))
        session.isPaused = false
        assertNotNull(session.place(0, GridPoint(0, 0)))
    }
}
```

`android/game/build.gradle.kts` içinde `tasks.test`:

```kotlin
tasks.test {
    useJUnitPlatform()
    // iOS ve sunucuyla ortak örnekler. Dosya değişince test yeniden çalışsın diye girdi olarak yazılır.
    val contracts = rootDir.resolve("../contracts/duel/v1")
    inputs.dir(contracts)
    systemProperty("contracts", contracts.path)
}
```

- [ ] **2. Kırmızı olduğunu gör:** `cd android && ./gradlew :game:test` → `Unresolved reference: ListPieces`

- [ ] **3. `PieceSource.kt`**

```kotlin
package com.eminalan.blocknova.game

/** Tepsiye gelecek parçaların kaynağı. */
interface PieceSource {
    fun reset()
    fun nextSet(board: GameBoard, streak: Int): List<BlockShapeType>
}

/** Verilen üçlüleri sırayla dağıtır, bitince başa döner. Düelloda sırayı sunucu gönderir. */
class ListPieces(private val sets: List<List<BlockShapeType>>) : PieceSource {
    private var dealt = 0

    init {
        require(sets.isNotEmpty() && sets.all { it.size == GameSession.TRAY_SIZE }) { "Parça listesi bozuk" }
    }

    override fun reset() {
        dealt = 0
    }

    override fun nextSet(board: GameBoard, streak: Int): List<BlockShapeType> = sets[dealt++ % sets.size]
}
```

- [ ] **4. `StuckRule.kt`**

```kotlin
package com.eminalan.blocknova.game

/** Hiçbir parça sığmayınca ne olur? */
sealed interface StuckRule {
    data object EndGame : StuckRule

    /** Tahta boşalır, ceza düşer, oyun sürer. Skor sıfırın altına inmez. */
    data class ClearBoard(val penalty: Int) : StuckRule
}
```

- [ ] **5. `ShapeDispenser.kt`:** sınıf `: PieceSource` olur, `reset` ve `nextSet` başına `override` gelir.

- [ ] **6. `GameSession.kt`**

`MoveOutcome`'un son alanı:

```kotlin
    /** Hamle kalmadığı için tahta boşaltıldı (yalnızca düello). */
    val didResetBoard: Boolean,
```

Kurucu ve yeni alan:

```kotlin
class GameSession(
    /** null ise oyun kaydedilmez ve kayıttan açılmaz. */
    private val saves: GameSaveStore? = null,
    /** null ise skor rekora sayılmaz. */
    private val highScores: HighScoreStore? = null,
    private val pieces: PieceSource = ShapeDispenser(),
    private val stuckRule: StuckRule = StuckRule.EndGame,
) {
    /** Açıkken hamle yapılamaz. */
    var isPaused = false
```

Boş olabilen depolar:

```kotlin
    val highScore: Int get() = highScores?.best ?: 0
    // init:         val saved = saves?.load()
    // restart:      saves?.delete()
    // place:        highScores?.record(score)
    // saveOrDelete: saves?.delete()  ve  saves?.save(...)
    // restore:      highScores?.record(saved.score)
```

`place` içinde ilk satır `if (isGameOver || isPaused) return null` olur. `isGameOver = !hasMove` satırının yerine:

```kotlin
        // Çarpan, sıfırlamadan önceki seriye aittir.
        val moveMultiplier = multiplier
        val didResetBoard = resolveStuck()
```

Dönen sonuçta `multiplier = moveMultiplier` ve `didResetBoard = didResetBoard` yazılır. `restore` içindeki
`isGameOver = !hasMove` da `resolveStuck()` olur. Yeni yöntem:

```kotlin
    /** Tahta boşaltıldıysa true döner. */
    private fun resolveStuck(): Boolean {
        isGameOver = false
        if (hasMove) return false
        when (stuckRule) {
            StuckRule.EndGame -> {
                isGameOver = true
                return false
            }
            is StuckRule.ClearBoard -> {
                // Her parça boş tahtaya sığar.
                board = GameBoard()
                score = (score - stuckRule.penalty).coerceAtLeast(0)
                streak = 0
                movesSinceClear = 0
                return true
            }
        }
    }
```

- [ ] **7. Yeşil olduğunu gör:** `cd android && ./gradlew :game:test :app:testDebugUnitTest :app:assembleDebug`
- [ ] **8. Commit:** `feat: Android oyun çekirdeğine düello kurallarını ekle` (`android/`)

---

## Görev 3: CI, belgeler ve yayın

- [ ] **1. `android-ci.yml`:** iki `paths` listesine de `"contracts/**"` ekle.
- [ ] **2. `ARCHITECTURE.md`,** "Bozulmaması gerekenler" altına:

```markdown
- Düello kuralları üç dilde yazılıdır: Swift, Kotlin (`android/game`) ve Go (ayrı repo, `blocknova-server`). `contracts/duel/v1` üçünü aynı tutar.
  Yayınlanmış örnekler değişmez; kural bilerek değişirse `DuelRules.version` artar ve `v2` klasörü açılır.
```

`android/README.md` içindeki "Testler iki tarafta aynıdır." cümlesi: "Düello kurallarını `contracts/duel/v1` örnekleri denetler."

- [ ] **3. Commit:** `ci: ortak örnekler değişince Android testlerini çalıştır`
- [ ] **4. Push, PR ve `main`'e birleştirme:** kullanıcı onaylayınca.
- [ ] **5. Sunucu:** `make contracts`, sonra `make check`. Beklenen: altı denetim de ✓.
- [ ] **6. Sunucu reposunu GitHub'da aç ve gönder:** kullanıcı onaylayınca. CI yeşil olmalı.

## Bitti sayılması için

- Üç dil aynı `games.json` ile geçiyor.
- Swift'te bilerek bozulan kural testi kırmızı yapıyor (Görev 1, adım 4).
- Canlı iOS uygulamasının kodu değişmedi: `git diff main -- BlockNova/` boş.

Sonraki plan: oda, kod ve WebSocket (2. aşama), sunucu reposunda.
