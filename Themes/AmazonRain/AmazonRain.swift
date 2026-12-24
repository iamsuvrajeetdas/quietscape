import AppKit

/// No character here. You are the one sitting in the tree.
let amazonRain = Theme(
    id: "amazon-canopy-rain", name: "Amazon Canopy Rain", icon: "leaf",
    mood: "A rainstorm, watched from the tallest tree",
    ground: rgb(24, 48, 34),
    ink: rgb(94, 140, 97),
    animation: { CanopyLayer($0) },
    mascot: nil,
    bar: stubbornCloud)

/// The forest is one still picture with a hole where the river is. The water lies behind it: rows of short dashes
/// that slide sideways by whole cells, near rows faster than far ones. Slanted rain falls in front and leaves rings on the river.
private final class CanopyLayer: Moving {
    private struct Row { let layer: CALayer, every: Int, end: CGFloat } // `end` is where the river stops
    private final class Drop {
        let layer = CALayer(), near: Bool
        var col = 0, row = 0            // the cell where it lands
        var steps = 0, ring = 0         // steps left to fall, then ticks left of the ring
        init(near: Bool) { self.near = near }
    }

    let layer = CALayer()
    private static let period = 48      // cells before the water repeats
    private let forest: Forest, cols: Int, rows: Int
    private let streaks: [CGImage], rings: [CGImage]
    private var water: [Row] = [], drops: [Drop] = []
    private let falls = [CALayer(), CALayer()] // far and near rain. Each slides as one, so a tick only touches the drops that land
    private var ticks = 0

    init(_ stage: Stage) {
        cols = stage.cols
        rows = stage.rows
        forest = Forest(stage)
        let ink = stage.dots.ink, period = CanopyLayer.period
        func picture(_ w: Int, _ h: Int, _ color: CGColor, _ dots: [(Int, Int, CGFloat)]) -> CGImage {
            image(CGFloat(w) * cell, CGFloat(h) * cell, stage.scale) { g in
                for (c, r, size) in dots { g.dot((CGFloat(c) + 0.5) * cell, (CGFloat(r) + 0.5) * cell, size, color) }
            }
        }
        let faded = ink.copy(alpha: 0.5)!
        streaks = [picture(2, 3, faded, [(0, 0, smallDot), (1, 2, smallDot)]),
                   picture(3, 5, ink, [(0, 0, bigDot), (1, 2, smallDot), (2, 4, smallDot)])]
        rings = [picture(7, 3, ink, [(2, 1, bigDot), (4, 1, bigDot)]),
                 picture(7, 3, ink, [(1, 1, smallDot), (5, 1, smallDot), (2, 2, smallDot), (4, 2, smallDot), (2, 0, smallDot), (4, 0, smallDot)]),
                 picture(7, 3, ink, [(0, 1, smallDot), (6, 1, smallDot)])]
        layer.anchorPoint = .zero

        // Eight rows of dashes, shared by the whole river. Longer dashes are used nearer.
        let dashes = (0..<8).map { n -> CGImage in
            var dots: [(Int, Int, CGFloat)] = [], c = 0
            while c < period - 2 {
                let long = min(period - 2 - c, 2 + n / 2 + Int.random(in: 0...3 + n / 2)), glint = Int.random(in: 0..<4) == 0
                for i in 0..<long { dots.append((c + i, 0, glint && i > 0 && i < long - 1 ? bigDot : smallDot)) }
                c += long + Int.random(in: 2...5 + n / 2)
            }
            return picture(period, 1, ink, dots)
        }
        for r in 0..<forest.horizon {
            guard let span = forest.span(r) else { continue }
            let near = 1 - Double(r) / Double(forest.horizon)
            if near > 0.45 && r % 2 == 1 { continue } // open water between the near ripples
            let row = CALayer()
            row.anchorPoint = .zero
            for i in 0...(span.count / period + 2) {
                let l = CALayer()
                l.contents = dashes[min(7, Int(near * 6) + r % 3)]
                l.contentsScale = stage.scale
                l.anchorPoint = .zero
                l.frame = CGRect(x: CGFloat(span.lowerBound + i * period - (r * 17) % period) * cell, y: CGFloat(r) * cell, width: CGFloat(period) * cell, height: cell)
                row.addSublayer(l)
            }
            layer.addSublayer(row)
            water.append(Row(layer: row, every: 5 + Int((1 - near) * 9) + r % 3, end: CGFloat(span.upperBound + 1) * cell))
        }

        let land = CALayer()
        land.contents = forest.picture(stage)
        land.contentsScale = stage.scale
        land.anchorPoint = .zero
        land.frame = CGRect(x: 0, y: 0, width: CGFloat(cols) * cell, height: CGFloat(forest.top) * cell)
        layer.addSublayer(land)

        for f in falls { f.anchorPoint = .zero; layer.addSublayer(f) }
        for i in 0..<max(4, cols * rows / 220) {
            let d = Drop(near: i % 3 == 0)
            d.layer.anchorPoint = .zero
            d.layer.contentsScale = stage.scale
            falls[d.near ? 1 : 0].addSublayer(d.layer)
            drops.append(d)
            restart(d)
            d.steps = Int.random(in: 1...d.steps)
            place(d)
        }
    }

    private func speed(_ d: Drop) -> Int { d.near ? 2 : 1 }

    private func restart(_ d: Drop) {
        d.col = Int.random(in: -rows / 2..<cols) // rain slants, so some of it lands left of the screen
        d.row = Int.random(in: 0..<max(1, forest.horizon))
        d.steps = (rows - d.row) / (2 * speed(d)) + Int.random(in: 1...8)
        d.layer.contents = streaks[d.near ? 1 : 0]
        d.layer.bounds.size = d.near ? CGSize(width: 3 * cell, height: 5 * cell) : CGSize(width: 2 * cell, height: 3 * cell)
    }

    private func spot(_ d: Drop) -> CGPoint {
        if d.ring > 0 { return CGPoint(x: CGFloat(d.col - 3) * cell, y: CGFloat(d.row - 1) * cell) }
        return CGPoint(x: CGFloat(d.col + d.steps * speed(d)) * cell, y: CGFloat(d.row + 2 * d.steps * speed(d)) * cell)
    }
    private func place(_ d: Drop) {
        let p = spot(d), f = falls[d.near ? 1 : 0].position
        d.layer.position = CGPoint(x: p.x - f.x, y: p.y - f.y)
    }
    private func shift(_ w: Row) -> CGFloat { -CGFloat(ticks / w.every % CanopyLayer.period) * cell }

    func tick() {
        ticks += 1
        for w in water where ticks % w.every == 0 { w.layer.position.x = shift(w) }
        for (i, f) in falls.enumerated() {
            f.position.x -= CGFloat(i + 1) * cell
            f.position.y -= CGFloat(i + 1) * 2 * cell
            if f.position.y < -100_000 { f.position = .zero; for d in drops where d.near == (i == 1) { place(d) } }
        }
        for d in drops {
            if d.ring > 0 {
                d.ring -= 1
                if d.ring == 0 { restart(d) } else if d.ring % 2 == 0 { d.layer.contents = rings[3 - d.ring / 2] }
            } else {
                d.steps -= 1
                if d.steps == 0 {
                    if forest.isWater(d.col, d.row) {
                        d.ring = 6
                        d.layer.contents = rings[0]
                        d.layer.bounds.size = CGSize(width: 7 * cell, height: 3 * cell)
                    } else { restart(d) }
                } else { continue }
            }
            place(d)
        }
    }

    /// The water must reach the right bank even when a row has slid as far as it goes.
    private func reaches(_ w: Row) -> Bool { w.layer.sublayers!.last!.frame.maxX - CGFloat(CanopyLayer.period - 1) * cell >= w.end }

    var inStep: Bool { water.allSatisfy { $0.layer.position.x == shift($0) && reaches($0) } && drops.allSatisfy { let f = falls[$0.near ? 1 : 0].position, p = $0.layer.position, s = spot($0); return abs(p.x + f.x - s.x) < 0.01 && abs(p.y + f.y - s.y) < 0.01 } }
}
