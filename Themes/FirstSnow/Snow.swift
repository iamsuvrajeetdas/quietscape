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

/// The snow itself: pure state on a dot grid, no drawing. Rows count up from the bottom.
struct Snow {
    struct Flake { var col: Int, row: Int, big: Bool }

    /// Flakes fall in six groups that each move as one: every tick, every 2nd tick (2 phases), every 3rd (3 phases).
    static let groupCount = 6
    static func group(_ i: Int) -> Int { let e = i % 3; return e * (e + 1) / 2 + (i / 3) % (e + 1) }

    /// Height of the resting snow in cells, from the left edge (0) to the right edge (1): a low bank, a valley and one round hill.
    static func hill(_ x: Double) -> Double {
        5 + 5 * exp(-pow((x - 0.12) / 0.17, 2)) + 13 * exp(-pow((x - 0.79) / 0.19, 2)) + 0.8 * sin(x * 31)
    }
    static let density = 0.014      // share of sky cells holding a flake
    static let bigShare = 0.3       // share of falling flakes drawn large
    static let keepBig = exp(-0.2)  // chance a buried large dot stays large each time snow lands on it

    let cols: Int, rows: Int
    let target: [Int]               // resting height of each column
    let still: Range<Int>           // columns under the character: snow never piles up here
    private(set) var drift: [[Bool]] // per column, bottom to top; true = large dot
    private(set) var flakes: [Flake] = []
    private var tick = 0, dice = Dice()

    init(cols: Int, rows: Int, floor: Int) {
        self.cols = cols
        self.rows = rows
        let target = (0..<cols).map { min(rows / 2, floor + Int(Snow.hill(Double($0) / Double(max(1, cols - 1))).rounded())) }
        self.target = target
        let stand = cols * 81 / 100
        still = max(0, stand - 2)..<min(cols, stand + 3)
        drift = target.map { h in
            (0..<h).map { r in Double.random(in: 0..<1) < pow(Snow.keepBig, Double(max(0, h - 2 - r))) }
        }
        let sky = target.reduce(0) { $0 + rows - $1 }
        for _ in 0..<Int(Double(sky) * Snow.density) {
            let c = Int.random(in: 0..<cols)
            flakes.append(Snow.newFlake(col: c, row: Int.random(in: target[c]..<rows)))
        }
    }

    private static func newFlake(col: Int, row: Int) -> Flake {
        Flake(col: col, row: row, big: Double.random(in: 0..<1) < bigShare)
    }

    /// Moves everything one tick. Returns the groups that dropped one cell, the flakes that also
    /// drifted sideways or started again at the top, and the columns whose drift changed.
    mutating func step() -> (dropped: [Int], jumped: [Int], piled: Set<Int>) {
        tick += 1
        let dropped = [0, 1 + tick % 2, 3 + tick % 3]
        var jumped: [Int] = [], piled: Set<Int> = []
        for i in flakes.indices where dropped.contains(Snow.group(i)) {
            flakes[i].row -= 1
            if Int.random(in: 0..<25, using: &dice) == 0 {
                flakes[i].col = min(cols - 1, max(0, flakes[i].col + (Bool.random(using: &dice) ? 1 : -1)))
                jumped.append(i)
            }
            let c = flakes[i].col
            if flakes[i].row < drift[c].count {
                if !still.contains(c) { land(c); piled.insert(c) }
                flakes[i] = Snow.newFlake(col: Int.random(in: 0..<cols), row: rows - 1)
                jumped.append(i)
            }
        }
        return (dropped, jumped, piled)
    }

    private mutating func land(_ c: Int) {
        for r in drift[c].indices.dropLast() where drift[c][r] {
            drift[c][r] = Double.random(in: 0..<1) < Snow.keepBig
        }
        drift[c].append(true)
        // The snow packs down again, so the drifts keep their shape however long this runs.
        if drift[c].count > target[c] + 1 { drift[c].removeFirst(2) }
    }
}
