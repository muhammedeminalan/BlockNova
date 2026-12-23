// Tepsiye gelecek 3 parçayı seçer.
//
// 1. Her sette bir küçük, bir büyük, bir de tahtanın durumuna uygun parça vardır.
// 2. Son gelen tip ve kategorilerin ağırlığı düşürülür; aynı parça üst üste yığılmaz.
// 3. Sığan parça varken sığmayan parça seçilmez; setten en az biri mutlaka oynanabilir.

import Foundation

nonisolated struct ShapeDispenser {
    private enum Hint { case horizontal, vertical, any }

    private static let maxConsecutiveRepeats = 2
    private static let historyCapacity = 6
    private static let hintThreshold = 5
    private static let repeatPenalty = 0.5
    private static let categoryPenalty = 0.65
    private static let crowdedThreshold = 0.58
    private static let crowdedHelperBoost = 1.25

    private static let smallPool: [BlockShapeType] = [
        .single, .horizontal2, .horizontal3, .vertical2, .vertical3, .square2x2, .miniL, .miniJ,
    ]
    private static let largePool = BlockShapeType.allCases.filter { !smallPool.contains($0) }
    private static let horizontalPool: [BlockShapeType] = [
        .horizontal2, .horizontal3, .horizontal4, .horizontal5, .rect2x3, .rect3x4, .sShape, .zShape,
    ]
    private static let verticalPool: [BlockShapeType] = [
        .vertical2, .vertical3, .vertical4, .vertical5, .rect3x2, .rect4x3,
        .lShape, .jShape, .lShapeUp, .lShapeUpLeft, .miniL, .miniJ, .miniLUp, .cornerShape,
    ]
    private static let commonTypes: Set<BlockShapeType> = Set(smallPool).union([.miniLUp])
    private static let rareTypes: Set<BlockShapeType> = [
        .singleGold, .horizontal5, .vertical5, .square3x3, .square4x4, .lShape4, .jShape4,
    ]
    /// Tahta kalabalıkken hafifçe öne çıkan kurtarıcı parçalar.
    private static let helperTypes = commonTypes.union([.singleGold])
    private static let zigzagTypes: Set<BlockShapeType> = [.sShape, .zShape]

    private var recent: [BlockShapeType] = []
    private var generator: any RandomNumberGenerator

    init(generator: any RandomNumberGenerator = SystemRandomNumberGenerator()) {
        self.generator = generator
    }

    mutating func reset() {
        recent.removeAll()
    }

    mutating func nextSet(for board: GameBoard) -> [BlockShapeType] {
        let fits = Dictionary(
            uniqueKeysWithValues: BlockShapeType.allCases.map { ($0, board.placementCount(for: $0.shape)) }
        )
        let isCrowded = board.fillRatio >= Self.crowdedThreshold

        var set: [BlockShapeType] = []
        for pool in [Self.smallPool, Self.largePool, pool(for: hint(for: board))] {
            let pick = pick(from: pool, avoiding: set, fits: fits, isCrowded: isCrowded)
            set.append(pick)
            remember(pick)
        }

        guard set.contains(where: { fits[$0, default: 0] > 0 }) else {
            return [.single, .horizontal2, .vertical2]
        }
        return set.shuffled(using: &generator)
    }

    // MARK: - Seçim

    private mutating func pick(
        from pool: [BlockShapeType],
        avoiding avoided: [BlockShapeType],
        fits: [BlockShapeType: Int],
        isCrowded: Bool
    ) -> BlockShapeType {
        var candidates = pool
        func narrow(_ keep: (BlockShapeType) -> Bool) {
            let narrowed = candidates.filter(keep)
            if !narrowed.isEmpty { candidates = narrowed }
        }

        narrow { !avoided.contains($0) }
        narrow { fits[$0, default: 0] > 0 }
        if recent.suffix(3).contains(where: Self.zigzagTypes.contains) {
            narrow { !Self.zigzagTypes.contains($0) }
        }
        let lastPicks = recent.suffix(Self.maxConsecutiveRepeats)
        if lastPicks.count == Self.maxConsecutiveRepeats, Set(lastPicks).count == 1 {
            narrow { $0 != lastPicks.first }
        }

        let weights = candidates.map { weight(of: $0, fits: fits, isCrowded: isCrowded) }
        var target = Int.random(in: 0..<weights.reduce(0, +), using: &generator)
        for (candidate, weight) in zip(candidates, weights) {
            target -= weight
            if target < 0 { return candidate }
        }
        return candidates[candidates.count - 1]
    }

    /// Her zaman en az 1: toplam ağırlık sıfır olamaz.
    private func weight(of type: BlockShapeType, fits: [BlockShapeType: Int], isCrowded: Bool) -> Int {
        let repeats = recent.count { $0 == type }
        let categoryRepeats = recent.count { $0.category == type.category }

        var weight = Double(baseWeight(of: type) * max(1, fits[type, default: 1]))
        weight *= pow(Self.repeatPenalty, Double(repeats))
        weight *= pow(Self.categoryPenalty, Double(categoryRepeats))
        if isCrowded, Self.helperTypes.contains(type) { weight *= Self.crowdedHelperBoost }
        return max(1, Int(weight.rounded()))
    }

    private func baseWeight(of type: BlockShapeType) -> Int {
        let category = switch type.category {
        case .micro, .line: 4
        case .rectangle: 5
        case .corner: 3
        case .zigzag: 1
        }
        if Self.commonTypes.contains(type) { return 10 * category }
        return (Self.rareTypes.contains(type) ? 3 : 6) * category
    }

    private mutating func remember(_ type: BlockShapeType) {
        recent.append(type)
        if recent.count > Self.historyCapacity { recent.removeFirst() }
    }

    // MARK: - Tahta analizi

    private func hint(for board: GameBoard) -> Hint {
        let lines = 0..<GameBoard.size
        let fullestRow = lines.map(board.filledCount(inRow:)).max() ?? 0
        let fullestCol = lines.map(board.filledCount(inCol:)).max() ?? 0
        guard max(fullestRow, fullestCol) >= Self.hintThreshold else { return .any }
        return fullestRow >= fullestCol ? .horizontal : .vertical
    }

    private func pool(for hint: Hint) -> [BlockShapeType] {
        switch hint {
        case .horizontal: Self.horizontalPool
        case .vertical: Self.verticalPool
        case .any: BlockShapeType.allCases
        }
    }
}
