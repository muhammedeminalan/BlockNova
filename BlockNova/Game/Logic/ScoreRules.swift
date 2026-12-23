nonisolated enum ScoreRules {
    static func points(forPlacing cellCount: Int) -> Int {
        switch cellCount {
        case ...0: 0
        case 1...2: cellCount * 5
        case 3...4: cellCount * 8
        case 5...9: cellCount * 12
        default: cellCount * 15
        }
    }

    static func points(forClearing lineCount: Int) -> Int {
        switch lineCount {
        case ...0: 0
        case 1: 100
        case 2: 300
        case 3: 600
        default: 1000 + (lineCount - 4) * 200
        }
    }
}
