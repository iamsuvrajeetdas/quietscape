import AppKit

/// The view from the top of a tall tree: a wide river winding to the horizon, trees of many heights on both banks,
/// and the leaves of your own tree in the corners. Worked out once, cell by cell, from far to near.
struct Forest {
    private struct Spot { var size: CGFloat = 0, fade: CGFloat = 1, water = false }

    let horizon: Int, top: Int          // rows
    private let cols: Int, floor: Int
    private var spots: [Spot]
    private var state: UInt64 = 7       // the same forest every time

    init(_ stage: Stage) {
        cols = stage.cols
        floor = Int((stage.dock / cell).rounded(.up))
        let open = Double(max(1, stage.rows - floor)), f = max(0.42, open / 122) // 1 on a MacBook; any smaller than 0.42 and trees stop looking like trees
        horizon = min(stage.rows, floor + Int(open * 0.47))
        top = min(stage.rows, horizon + Int(26 * f) + 2)
        spots = Array(repeating: Spot(), count: cols * top)
        for r in 0..<horizon {
            let (middle, half) = river(r)
            for c in 0..<cols where abs(Double(c) - middle) < half { spots[r * cols + c].water = true }
        }
        plant(f)
        leaves(f)
    }

    private mutating func roll() -> Double {
        state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
        return Double((state >> 33) % 10_000) / 10_000
    }

    /// How near a row is: 0 at the horizon, 1 at the bottom.
    private func near(_ r: Double) -> Double { min(1, max(0, (Double(horizon) - r) / Double(max(1, horizon - floor)))) }

    /// Middle and half width of the river, in cells.
    private func river(_ r: Int) -> (Double, Double) {
        let d = near(Double(r))
        return (Double(cols) * (0.48 + 0.15 * sin(0.3 + 6.6 * pow(d, 0.6)) * (0.6 + 0.4 * d)), Double(cols) * (0.03 + 0.29 * pow(d, 1.05)))
    }

    func isWater(_ c: Int, _ r: Int) -> Bool { c >= 0 && c < cols && r >= 0 && r < top && spots[r * cols + c].water }

    /// First to last water cell in a row.
    func span(_ r: Int) -> ClosedRange<Int>? {
        let wet = (0..<cols).filter { isWater($0, r) }
        return wet.isEmpty ? nil : wet.first!...wet.last!
    }

    private mutating func plant(_ f: Double) {
        var d = 0.0
        while d <= 1.08 {
            let base = Double(horizon) - d * Double(horizon - floor), size = f * (2.2 + 9 * d), fade = CGFloat(0.42 + 0.5 * min(1, d))
            var x = -size * roll()
            while x < Double(cols) + size {
                let wide = size * (0.7 + 0.65 * roll()), lift = size * 1.5 * roll()
                // Keep the water in sight: no tree on it, and none hiding a bend behind it.
                let clear = [0, lift, lift + wide].allSatisfy { up in
                    let (middle, half) = river(max(0, Int(base + up)))
                    return base + up >= Double(horizon) || abs(x - middle) > half + wide * 0.7
                }
                if clear { crown(x, base + lift, wide, wide * 0.8, fade) }
                x += wide * (1.15 + 0.5 * roll())
            }
            d += 0.05 + 0.12 * d
        }
        // A few giants that rise above the horizon: how near, how far across, how high above it, how wide.
        for (d, across, high, wide) in [(0.1, 0.36, 5.0, 5.5), (0.16, 0.7, 8, 7), (0.3, 0.15, 14, 11), (0.42, 0.87, 18, 14)] {
            let base = Double(horizon) - d * Double(horizon - floor), y = Double(horizon) + high * f, x = across * Double(cols), w = wide * f
            let fade = CGFloat(0.55 + 0.8 * d)
            crown(x - w * 0.6, y - w * 0.62, w * 0.42, w * 0.2, fade)
            crown(x + w * 0.62, y - w * 0.4, w * 0.45, w * 0.2, fade)
            crown(x, y, w, w * 0.36, fade)
            trunk(x, base, y - w * 0.18, fade, wide: f > 0.6)
            crown(x - w * 0.3, base, w * 0.6, w * 0.4, fade * 0.8) // bushes hide the foot
            crown(x + w * 0.5, base - 1, w * 0.5, w * 0.35, fade * 0.8)
        }
    }

    private mutating func set(_ c: Int, _ r: Int, _ size: CGFloat, _ fade: CGFloat) {
        guard c >= 0, c < cols, r >= 0, r < top else { return }
        spots[r * cols + c] = Spot(size: size, fade: fade)
    }

    private mutating func trunk(_ x: Double, _ from: Double, _ to: Double, _ fade: CGFloat, wide: Bool) {
        for r in Int(from)...max(Int(from), Int(to)) {
            let thick: [(Int, CGFloat)] = [(-2, 0), (-1, bigDot), (0, bigDot), (1, 0)], thin: [(Int, CGFloat)] = [(-1, 0), (0, smallDot), (1, 0)]
            for (dx, size) in wide ? thick : thin { set(Int(x) + dx, r, size, fade) }
        }
    }

    /// A round, slightly lumpy treetop. Light comes from the upper left, and an empty rim sets it off from the trees behind.
    private mutating func crown(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ fade: CGFloat) {
        let turn = roll() * 6
        for c in Int(x - w * 1.2) - 2...Int(x + w * 1.2) + 2 {
            for r in Int(y - h * 1.2) - 2...Int(y + h * 1.2) + 2 {
                let dx = (Double(c) - x) / w, dy = (Double(r) - y) / h, d = hypot(dx, dy), a = atan2(dy, dx)
                let edge = 1 + 0.04 * sin(5 * a + turn) + 0.03 * sin(9 * a - turn), light = 0.85 * dy - 0.5 * dx
                if d > edge + 1.1 / min(w, h) { continue }
                if d > edge { set(c, r, 0, 1); continue }
                let rim = d > edge - 1.2 / min(w, h)
                if rim && light > 0.15 && w > 3 { set(c, r, bigDot, fade) }
                else if light > -0.3 || (c + r) % 2 == 0 { set(c, r, smallDot, fade) }
                else { set(c, r, 0, 1) }
            }
        }
    }

    /// Your own tree: big leaves reaching in from both lower corners. Only outlines and veins, so they stay apart from the forest.
    private mutating func leaves(_ f: Double) {
        let width = Double(cols), degrees = Double.pi / 180
        for (x, y, angle, long) in [(-3.0, 12.0, 58.0, 30.0), (-4, -3, 12, 44), (-4, 4, 36, 42),
                                    (width + 3, 14, 118, 32), (width + 4, -3, 167, 48), (width + 4, 5, 143, 46)] {
            if f < 0.6 && abs(angle - 90) < 70 { continue } // room for one leaf a side in a preview
            leaf(x, Double(floor) + y * f, angle * degrees, long * f, long * 0.19 * f)
        }
    }

    private mutating func leaf(_ x: Double, _ y: Double, _ angle: Double, _ long: Double, _ half: Double) {
        let reach = Int(long) + 3
        for c in Int(x) - reach...Int(x) + reach {
            for r in Int(y) - reach...Int(y) + reach {
                let dx = Double(c) - x, dy = Double(r) - y
                let t = (dx * cos(angle) + dy * sin(angle)) / long, s = dy * cos(angle) - dx * sin(angle), off = abs(s)
                guard t > 0, t < 1.05 else { continue }
                let w = half * sin(.pi * pow(min(1, t), 0.75))
                if off > w + 1.6 { continue }
                let line = off <= w && (off > w - 1 || off < 0.5)
                let vein = off <= w && (t * long - off * 0.9).truncatingRemainder(dividingBy: 6) < 1 && t * long > off
                set(c, r, line ? bigDot : vein ? smallDot : 0, 1)
            }
        }
    }

    func picture(_ stage: Stage) -> CGImage {
        image(CGFloat(cols) * cell, CGFloat(top) * cell, stage.scale) { g in
            for r in 0..<top { for c in 0..<cols {
                let s = spots[r * cols + c]
                if s.water { continue }
                g.setFillColor(stage.ground)
                if r < horizon { g.fill(CGRect(x: CGFloat(c) * cell, y: CGFloat(r) * cell, width: cell, height: cell)) }
                if s.size > 0 { g.dot((CGFloat(c) + 0.5) * cell, (CGFloat(r) + 0.5) * cell, s.size, stage.dots.ink.copy(alpha: s.fade)!) }
            } }
        }
    }
}
