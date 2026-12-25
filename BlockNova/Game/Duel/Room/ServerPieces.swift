/// Sunucunun tur başında gönderdiği parçalar. Liste biterse başa döner; sunucu da aynısını yapar.
nonisolated struct ServerPieces: PieceSource {
    private let sets: [[BlockShapeType]]
    private var dealt = 0

    /// Bu sürümün tanımadığı parça varsa ya da liste bozuksa nil döner.
    init?(names: [[String]]) {
        let sets = names.map { $0.compactMap(BlockShapeType.init(rawValue:)) }
        // Tanınmayan ad atlandığı için eksik kalan set de burada yakalanır.
        guard !sets.isEmpty, names.allSatisfy({ $0.count == GameSession.traySize }),
              sets.allSatisfy({ $0.count == GameSession.traySize }) else { return nil }
        self.sets = sets
    }

    mutating func reset() {
        dealt = 0
    }

    mutating func nextSet(for board: GameBoard, streak: Int) -> [BlockShapeType] {
        defer { dealt += 1 }
        return sets[dealt % sets.count]
    }
}
