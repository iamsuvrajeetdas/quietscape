import Foundation

/// Quick random numbers (SplitMix64). The system's are made for secrets and cost 15% of all the work here.
struct Dice: RandomNumberGenerator {
    var state = UInt64.random(in: .min ... .max)
    mutating func next() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }
}

/// The falling snow: pure state on a dot grid, no drawing. Rows count up from the bottom.
struct Snow {
    struct Flake { var col: Int, row: Int, big: Bool }

    /// Flakes fall in six groups that each move as one: every tick, every 2nd tick (2 phases), every 3rd (3 phases).
    static let groupCount = 6
    static func group(_ i: Int) -> Int { let e = i % 3; return e * (e + 1) / 2 + (i / 3) % (e + 1) }

    static let density = 0.016      // share of sky cells holding a flake
    static let bigShare = 0.25      // share of flakes drawn large

    let cols: Int, rows: Int
    let land: [Int]                 // the row in each column where a flake is gone
    private(set) var flakes: [Flake] = []
    private var tick = 0, dice = Dice()

    init(cols: Int, rows: Int, land: [Int]) {
        self.cols = cols
        self.rows = rows
        self.land = land
        let sky = land.reduce(0) { $0 + rows - $1 }
        for _ in 0..<Int(Double(sky) * Snow.density) {
            let c = Int.random(in: 0..<cols)
            flakes.append(Snow.newFlake(col: c, row: Int.random(in: land[c]..<rows)))
        }
    }

    private static func newFlake(col: Int, row: Int) -> Flake {
        Flake(col: col, row: row, big: Double.random(in: 0..<1) < bigShare)
    }

    /// Moves everything one tick. Returns the groups that dropped one cell, and the flakes that also drifted sideways or started again at the top.
    mutating func step() -> (dropped: [Int], jumped: [Int]) {
        tick += 1
        let dropped = [0, 1 + tick % 2, 3 + tick % 3]
        var jumped: [Int] = []
        for i in flakes.indices where dropped.contains(Snow.group(i)) {
            flakes[i].row -= 1
            if Int.random(in: 0..<25, using: &dice) == 0 {
                flakes[i].col = min(cols - 1, max(0, flakes[i].col + (Bool.random(using: &dice) ? 1 : -1)))
                jumped.append(i)
            }
            if flakes[i].row < land[flakes[i].col] {
                flakes[i] = Snow.newFlake(col: Int.random(in: 0..<cols, using: &dice), row: rows - 1)
                jumped.append(i)
            }
        }
        return (dropped, jumped)
    }
}
