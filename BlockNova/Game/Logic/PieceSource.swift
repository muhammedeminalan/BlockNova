/// Tepsiye gelecek parçaların kaynağı.
nonisolated protocol PieceSource {
    mutating func reset()
    mutating func nextSet(for board: GameBoard, streak: Int) -> [BlockShapeType]
}
