// Tepsiye gelecek 3 parçayı seçer.
//
// 1. Dağıtılan üç parçanın hepsi, doğru sırayla, mutlaka yerleşebilir. Bu aramayla kanıtlanır.
// 2. Zorluk dalgalanır: oyun kolay başlar, zorlaşır, ara ara nefes aldırır.
// 3. Tahta dolunca ya da kombo sürerken çizgi kırabilen setler öne çıkar.
// 4. Tahta boşalmaya yakınsa bazen onu tam boşaltacak parçalar gelir.

import Foundation

nonisolated struct ShapeDispenser: PieceSource {
    private static let setSize = 3
    private static let candidateCount = 16
    private static let searchBudget = 6000
    private static let historyCapacity = 6
    private static let repeatPenalty = 0.45
    private static let crowdedThreshold = 0.38
    private static let finisherMaxFilled = 24
    private static let finisherChance = 0.35

    private var recent: [BlockShapeType] = []
    private var dealCount = 0
    private var generator: any RandomNumberGenerator

    init(generator: any RandomNumberGenerator = SystemRandomNumberGenerator()) {
        self.generator = generator
    }

    mutating func reset() {
        recent.removeAll()
        dealCount = 0
    }

    mutating func nextSet(for board: GameBoard, streak: Int = 0) -> [BlockShapeType] {
        let mask = BoardMask(board)
        let set = finisher(for: mask) ?? bestCandidate(for: mask, streak: streak) ?? fallback(for: mask)
        dealCount += 1
        recent = Array((recent + set).suffix(Self.historyCapacity))
        return set.shuffled(using: &generator)
    }

    // MARK: - Set seçimi

    private mutating func bestCandidate(for board: BoardMask, streak: Int) -> [BlockShapeType]? {
        let weights = BlockShapeType.allCases.map(weight)
        let candidates = (0..<Self.candidateCount)
            .map { _ in randomSet(weights: weights) }
            .filter { set in
                var budget = Self.searchBudget
                return board.canPlaceAll(set, budget: &budget)
            }
        guard let first = candidates.first else { return nil }
        guard Double.random(in: 0..<1, using: &generator) < helpChance(for: board, streak: streak) else { return first }

        // Eşitlikte küçük parçalı set: yer açması daha kolaydır.
        return candidates.map { set in
            (set: set, value: set.reduce(0) { $0 + board.bestClear(with: $1) * 10 - $1.shape.cells.count })
        }
        .max { $0.value < $1.value }?.set
    }

    /// Yardımcı set gelme olasılığı.
    private func helpChance(for board: BoardMask, streak: Int) -> Double {
        let fillRatio = Double(board.filledCount) / Double(GameBoard.size * GameBoard.size)
        if fillRatio >= Self.crowdedThreshold { return 0.95 }
        return (streak > 0 ? 0.75 : 0.6) - 0.25 * difficulty
    }

    private mutating func finisher(for board: BoardMask) -> [BlockShapeType]? {
        guard !board.isEmpty, board.filledCount <= Self.finisherMaxFilled,
              Double.random(in: 0..<1, using: &generator) < Self.finisherChance else { return nil }
        let types = BlockShapeType.allCases.filter { $0.shape.cells.count > 1 }.shuffled(using: &generator)
        guard var set = board.emptyingSequence(from: types, depth: Self.setSize) else { return nil }
        // Tahta boşaldıktan sonra her parça sığar.
        let weights = BlockShapeType.allCases.map(weight)
        while set.count < Self.setSize { set.append(randomType(weights: weights, excluding: set)) }
        return set
    }

    /// Hiçbir aday kanıtlanamazsa set, tahtada sırayla denenerek kurulur. Dolu çizgi hep silindiği için
    /// tahtada en az 8 boş hücre vardır; bu yüzden tek hücrelik parça her adımda sığar.
    private mutating func fallback(for board: BoardMask) -> [BlockShapeType] {
        var board = board
        var set: [BlockShapeType] = []
        for _ in 0..<Self.setSize {
            let options = BlockShapeType.allCases.shuffled(using: &generator).compactMap { type in
                BoardMask.placements(of: type).first(where: board.fits).map { (type: type, piece: $0) }
            }
            let fresh = options.filter { !set.contains($0.type) }
            guard let pick = (fresh.isEmpty ? options : fresh).max(by: {
                board.placing($0.piece).lines < board.placing($1.piece).lines
            }) else { return set + Array(repeating: .single, count: Self.setSize - set.count) }
            set.append(pick.type)
            board = board.placing(pick.piece).board
        }
        return set
    }

    // MARK: - Rastgele seçim

    private mutating func randomSet(weights: [Double]) -> [BlockShapeType] {
        var set: [BlockShapeType] = []
        while set.count < Self.setSize { set.append(randomType(weights: weights, excluding: set)) }
        return set
    }

    private mutating func randomType(weights: [Double], excluding used: [BlockShapeType]) -> BlockShapeType {
        let options = zip(BlockShapeType.allCases, weights).filter { !used.contains($0.0) }
        var target = Double.random(in: 0..<options.reduce(0) { $0 + $1.1 }, using: &generator)
        for (type, weight) in options {
            target -= weight
            if target < 0 { return type }
        }
        return .single
    }

    /// 0 kolay, 1 zor. İlk 35 dağıtımda yükselir, sonra 14 dağıtımlık dalgalarla iner çıkar.
    private var difficulty: Double {
        let ramp = min(1, Double(dealCount) / 35)
        let wave = 0.75 + 0.25 * sin(Double(dealCount) * 2 * .pi / 14)
        return ramp * wave
    }

    private func weight(of type: BlockShapeType) -> Double {
        let isLarge = type.shape.cells.count >= 5
        let sizeFactor = isLarge ? 0.5 + 0.9 * difficulty : 1.2 - 0.3 * difficulty
        let repeats = recent.count { $0 == type }
        return Self.baseWeight(of: type) * sizeFactor * pow(Self.repeatPenalty, Double(repeats))
    }

    /// Parçaların gelme sıklığı. Yönleri çok olan şekillerin tek yönü düşük tutulur.
    private static func baseWeight(of type: BlockShapeType) -> Double {
        switch type {
        case .single: 3
        case .singleGold: 1
        case .horizontal2, .vertical2: 5
        case .horizontal3, .vertical3: 9
        case .horizontal4, .vertical4: 7
        case .horizontal5, .vertical5: 4
        case .square2x2: 10
        case .rect2x3, .rect3x2: 6
        case .square3x3: 6
        case .rect3x4, .rect4x3: 0.8
        case .square4x4: 0.3
        case .miniL, .miniJ, .miniLUp, .cornerShape: 4
        case .lShape, .jShape, .lShapeUp, .lShapeUpLeft, .lFlat, .jFlat, .lFlatDown, .jFlatDown: 3
        case .lShape4, .jShape4: 1
        case .tUp, .tDown, .tLeft, .tRight: 1.6
        case .sShape, .zShape, .sVertical, .zVertical: 1
        case .bigCornerTopLeft, .bigCornerTopRight, .bigCornerBottomLeft, .bigCornerBottomRight: 1.5
        case .diagonal2Down, .diagonal2Up: 1
        case .diagonal3Down, .diagonal3Up: 0.6
        }
    }
}
