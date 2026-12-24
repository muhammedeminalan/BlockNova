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
