import AppKit

/// The still part of the scene: a far line of small firs, and a few tall ones near you. Worked out once, cell by cell, from far to near.
struct Firs {
    private struct Spot { var size: CGFloat = 0, fade: CGFloat = 1 }
    let top: Int                        // rows
    private let cols: Int
    private var spots: [Spot]

    /// `snow` is the resting height of the snow in each column.
    init(_ stage: Stage, on snow: [Int]) {
        cols = stage.cols
        let floor = (stage.dock / cell).rounded(.up), f = max(0.4, (Double(stage.rows) - floor) / 122) // 1 on a MacBook
        top = max(1, min(stage.rows, (snow.prefix(cols / 4 + 1).max() ?? 0) + Int(56 * f) + 3)) // just above the tallest fir
        spots = Array(repeating: Spot(), count: cols * top)
        let width = Double(cols)
        var x = -2.0
        while x < width + 4 { // the far side of the valley
            let u = x / width
            fir(x, floor + f * (14 + 4 * sin(u * 6 + 0.8) + 2 * sin(u * 15)), f * (7 + 8 * noise(x * 0.9, 3, 5)), 0.5)
            x += f * (3 + 3 * noise(x, 9, 6))
        }
        for (across, high) in [(0.262, 17.0), (0.965, 36), (0.205, 31), (0.135, 40), (0.055, 56)] {
            if f < 0.6 && (0.1...0.9).contains(across) { continue } // a preview has room for the outer two
            let c = min(cols - 1, Int(across * width))
            fir(across * width, Double(snow[c]) - 1, f * high, 0.92)
        }
        for c in 0..<cols { for r in 0..<min(top, snow[c] + 1) { spots[r * cols + c].size = 0 } } // the snow in front hides their feet
    }

    /// Tiers of branches with hanging tips. Snow lies on their upper sides, a shadow parts them, and light comes from the left.
    private mutating func fir(_ x: Double, _ foot: Double, _ high: Double, _ fade: CGFloat) {
        let rows = max(4, Int(high)), tier = max(3, high / 5.5), near = high > 14
        for down in 0..<rows {
            let y = Int(foot) + 2 + rows - down, reach = Int(0.4 * Double(down)) + 3
            for c in Int(x) - reach...Int(x) + reach {
                let off = abs(Double(c) - x.rounded()), hang = Double(down) - 0.45 * off
                guard hang >= 0 else { continue }
                let step = hang.truncatingRemainder(dividingBy: tier), half = 0.24 * (hang - step) + 0.62 * step + 0.4
                if off > half + 1.1 { continue }
                if off > half || (near && step < 1 && hang > tier) { set(c, y, 0, 1); continue } // rim and shadow stay empty
                let left = Double(c) < x + 0.3 * half
                if near && off > half - 1.1 && (left || (c + y) % 2 == 0) { set(c, y, bigDot, fade) }
                else if left || (c + y) % 2 == 0 { set(c, y, smallDot, fade) }
                else { set(c, y, 0, 1) }
            }
        }
        for y in Int(foot)...Int(foot) + 3 { set(Int(x.rounded()), y, smallDot, fade) }
    }

    private mutating func set(_ c: Int, _ r: Int, _ size: CGFloat, _ fade: CGFloat) {
        if c >= 0, c < cols, r >= 0, r < top { spots[r * cols + c] = Spot(size: size, fade: fade) }
    }

    func picture(_ stage: Stage) -> CGImage {
        image(CGFloat(cols) * cell, CGFloat(top) * cell, stage.scale) { g in
            for r in 0..<top { for c in 0..<cols {
                let s = spots[r * cols + c]
                if s.size > 0 { g.dot((CGFloat(c) + 0.5) * cell, (CGFloat(r) + 0.5) * cell, s.size, stage.dots.ink.copy(alpha: s.fade)!) }
            } }
        }
    }
}
