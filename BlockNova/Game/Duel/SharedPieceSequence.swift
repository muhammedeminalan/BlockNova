// Düelloda iki oyuncuya aynı parçaları verir. Tahtaya bakmaz: baksaydı iki telefonda farklı parça çıkardı.
//
// Rastgelelik ve sıralama burada elle yazılıdır. Swift'in `shuffled` ve `random(in:)` yöntemleri
// sürümden sürüme değişebilir; o zaman iki telefon aynı tohumla farklı parça görürdü.

nonisolated struct SharedPieceSequence: PieceSource {
    private static let setSize = 3

    private let seed: UInt64
    private var state: UInt64

    init(seed: UInt64) {
        self.seed = seed
        state = seed
    }

    mutating func reset() {
        state = seed
    }

    mutating func nextSet(for board: GameBoard, streak: Int) -> [BlockShapeType] {
        var set: [BlockShapeType] = []
        while set.count < Self.setSize {
            let type = nextType()
            if !set.contains(type) { set.append(type) }
        }
        return set
    }

    private mutating func nextType() -> BlockShapeType {
        var target = Int(next() % UInt64(Self.totalWeight))
        for (type, weight) in Self.weights {
            target -= weight
            if target < 0 { return type }
        }
        return .single
    }

    /// SplitMix64.
    private mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }

    /// Sığacağı kanıtlanmadığı için küçük parçalar öndedir; en büyük üç parça hiç gelmez.
    private static let weights: [(BlockShapeType, Int)] = [
        (.single, 4), (.horizontal2, 7), (.vertical2, 7),
        (.horizontal3, 10), (.vertical3, 10), (.horizontal4, 6), (.vertical4, 6),
        (.horizontal5, 3), (.vertical5, 3),
        (.square2x2, 10), (.rect2x3, 4), (.rect3x2, 4), (.square3x3, 3),
        (.miniL, 5), (.miniJ, 5), (.miniLUp, 5), (.cornerShape, 5),
        (.lShape, 2), (.jShape, 2), (.lShapeUp, 2), (.lShapeUpLeft, 2),
        (.lFlat, 2), (.jFlat, 2), (.lFlatDown, 2), (.jFlatDown, 2),
        (.tUp, 2), (.tDown, 2), (.tLeft, 2), (.tRight, 2),
        (.sShape, 1), (.zShape, 1), (.sVertical, 1), (.zVertical, 1),
        (.diagonal2Down, 1), (.diagonal2Up, 1),
    ]
    private static let totalWeight = weights.reduce(0) { $0 + $1.1 }
}
