import AppKit

/// No character here. You are the one awake in the attic.
let rooftops = Theme(
    id: "rain-rooftops", name: "Rooftops Vanilla", icon: "cloud.rain",
    mood: "Soft rain on a sleeping town",
    ground: rgb(20, 25, 36),
    ink: rgb(92, 112, 136),
    animation: { RooftopRain($0) },
    mascot: nil,
    bar: leakyRoof)

/// The town is one still picture. The rain hangs in two groups, far and near, and each falls as one, so a tick only touches the drops that land.
private final class RooftopRain: Moving {
    private final class Drop {
        let layer = CALayer(), near: Bool
        var col = 0, row = 0        // the cell where it lands
        var steps = 0, splash = 0   // steps left to fall, then ticks left of the splash
        init(near: Bool) { self.near = near }
    }

    let layer = CALayer()
    private let cols: Int, rows: Int, landing: [Int] // every cell that rain can hit, row * cols + column
    private let falling: [CGImage], splashing: [CGImage]
    private let falls = [CALayer(), CALayer()]
    private var drops: [Drop] = []

    init(_ stage: Stage) {
        cols = max(1, stage.cols); rows = max(1, stage.rows)
        let town = Town(cols, rows), ink = stage.dots.ink, faded = ink.copy(alpha: 0.5)!
        landing = town.landing
        func picture(_ w: Int, _ h: Int, _ color: CGColor, _ dots: [(Int, Int, CGFloat)]) -> CGImage {
            image(CGFloat(w) * cell, CGFloat(h) * cell, stage.scale) { g in
                for (c, r, size) in dots { g.dot((CGFloat(c) + 0.5) * cell, (CGFloat(r) + 0.5) * cell, size, color) }
            }
        }
        falling = [picture(1, 3, faded, [(0, 0, smallDot), (0, 1, smallDot)]), picture(1, 3, ink, [(0, 0, bigDot), (0, 1, smallDot), (0, 2, smallDot)])]
        splashing = [picture(5, 2, ink, [(1, 0, smallDot), (3, 0, smallDot)]), picture(5, 2, ink, [(0, 1, smallDot), (4, 1, smallDot)])]

        let size = CGSize(width: CGFloat(cols) * cell, height: CGFloat(rows) * cell)
        layer.anchorPoint = .zero
        layer.frame = CGRect(origin: .zero, size: size)
        layer.contentsScale = stage.scale
        layer.contents = image(size.width, size.height, stage.scale) { g in
            for r in 0..<town.rows { for c in 0..<town.cols {
                let (dot, fade) = town[c, r]
                if dot > 0 { g.dot((CGFloat(c) + 0.5) * cell, (CGFloat(r) + 0.5) * cell, dot == 2 ? bigDot : smallDot, ink.copy(alpha: fade)!) }
            } }
        }
        for f in falls { f.anchorPoint = .zero; layer.addSublayer(f) }
        for i in 0..<max(4, cols * rows / 230) {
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

    private func speed(_ d: Drop) -> Int { d.near ? 3 : 2 }

    private func restart(_ d: Drop) {
        let spot = landing.randomElement() ?? 0
        (d.col, d.row) = (spot % cols, spot / cols)
        d.steps = (rows - d.row) / speed(d) + Int.random(in: 1...8)
        d.layer.contents = falling[d.near ? 1 : 0]
        d.layer.bounds.size = CGSize(width: cell, height: 3 * cell)
    }

    private func spot(_ d: Drop) -> CGPoint {
        d.splash > 0 ? CGPoint(x: CGFloat(d.col - 2) * cell, y: CGFloat(d.row) * cell) : CGPoint(x: CGFloat(d.col) * cell, y: CGFloat(d.row + d.steps * speed(d)) * cell)
    }
    private func place(_ d: Drop) {
        let p = spot(d)
        d.layer.position = CGPoint(x: p.x, y: p.y - falls[d.near ? 1 : 0].position.y)
    }

    func tick() {
        for (i, f) in falls.enumerated() {
            f.position.y -= CGFloat(i + 2) * cell
            if f.position.y < -100_000 { f.position.y = 0; for d in drops where d.near == (i == 1) { place(d) } } // before the numbers get too large to be exact
        }
        for d in drops {
            if d.splash > 0 {
                d.splash -= 1
                if d.splash == 0 { restart(d) } else if d.splash == 2 { d.layer.contents = splashing[1] }
            } else {
                d.steps -= 1
                guard d.steps == 0 else { continue }
                d.splash = 4
                d.layer.contents = splashing[0]
                d.layer.bounds.size = CGSize(width: 5 * cell, height: 2 * cell)
            }
            place(d)
        }
    }

    var inStep: Bool { drops.allSatisfy { let p = $0.layer.position, s = spot($0); return p.x == s.x && abs(p.y + falls[$0.near ? 1 : 0].position.y - s.y) < 0.01 } }
}

/// The town by night in true perspective. Every cell first gets a code for what is there, and the codes then become dots.
/// So each roof has one clean outline, and nothing shines through it.
private struct Town {
    private enum Part: UInt32 { case none, dash, bright, dim, wall, lamp, ink } // `bright` and `dim` are the two slopes of a roof
    private var l: Land
    private var size: [UInt8] = []
    var cols: Int { l.p.w }
    var rows: Int { l.p.h }
    private(set) var landing: [Int] = []

    /// 0 for no dot, 1 for a small one, 2 for a big one, and how strong it is.
    subscript(c: Int, r: Int) -> (UInt8, CGFloat) { (size[r * cols + c], CGFloat(1 - 0.66 * smooth(110, 380, Double(l.depth[r * cols + c])))) }

    private static func street(_ z: Double) -> Double { 30 * sin(z / 88 - 0.6) + 0.16 * z }

    init(_ cols: Int, _ rows: Int) {
        l = Land(CGSize(width: cols, height: rows), Camera(eye: 62, yaw: 0.16, horizon: 0.75, focal: 1.15), side: 1)
        for i in 0..<l.p.w * l.p.h { l.p[i % l.p.w, i / l.p.w] = 0 }
        l.ground(near: 14, far: 900, height: { _, _ in (0, 0) }) { p, s in // the long line that leads away: a wet street
            let shine = abs(s.x - Town.street(s.z)) < 4 && noise(Double(s.px) * 0.3, Double(s.py) * 1.9, 62) > 0.52
            p[s.px, s.py] = s.depth < 420 && s.py % 2 == 0 && shine ? Part.dash.rawValue : 0
        }
        houses()
        ink()
        hills()
        landing = (0..<l.p.w * l.p.h).filter { l.depth[$0] < 500 }
        attic()
    }

    private mutating func houses() {
        let clock = (-22.0, 196.0)
        var list: [(x: Double, z: Double, d: Double, n: Int)] = []
        for row in -16...16 where row != 0 { for k in 0..<17 {
            let n = row * 100 + k, z = 62 + Double(k) * 23 + 6 * noise(Double(n), 1, 63) + (row % 2 == 0 ? 11 : 0)
            let x = Town.street(z) + Double(row) * 19 + (row > 0 ? -5 : 5) + 4 * (noise(Double(n), 2, 64) - 0.5)
            if noise(Double(n), 3, 65) > 0.08, hypot(x - clock.0, z - clock.1) > 17 { list.append((x, z, l.spot(x, 0, z).d, n)) }
        } }
        list.append((clock.0, clock.1, l.spot(clock.0, 0, clock.1).d, 0)) // no house has the number 0
        let awake = list.min { hypot($0.x - 14, $0.z - 126) < hypot($1.x - 14, $1.z - 126) }!.n
        for (i, h) in list.sorted(by: { $0.d > $1.d }).enumerated() where h.d > 40 {
            if h.n == 0 { tower(h.x, h.z, i + 1) } else { house(h.x, h.z, h.n, i + 1, awake: h.n == awake) }
        }
    }

    /// Everybody sleeps, so the windows are dark, except one.
    private mutating func house(_ x: Double, _ z: Double, _ n: Int, _ id: Int, awake: Bool) {
        let k = Double(n), w = 11 + 3 * noise(k, 4, 66), deep = 10 + 2 * noise(k, 5, 67), wall = 4 + 4 * noise(k, 6, 68), top = wall + 5.5
        let across = noise(k, 7, 69) > 0.42, o = rect(x, z, w, deep, turn: 0.3 * (noise(k, 8, 70) - 0.5))
        func code(_ p: Part) -> UInt32 { UInt32(id) * 8 + p.rawValue }
        l.block(o, 0, wall, top: { _, _, _, _ in code(.wall) }) { _, u, v, _, _ in code(awake && v > 0.35 && v < 0.85 && u > 0.36 && u < 0.64 ? .lamp : .wall) }
        func mid(_ i: Int) -> (Double, Double, Double) { let a = o[i], b = o[(i + 1) % 4]; return ((a.0 + b.0) / 2, top, (a.1 + b.1) / 2) }
        func at(_ i: Int) -> (Double, Double, Double) { (o[i].0, wall, o[i].1) }
        if across {
            l.face([at(2), at(3), mid(3), mid(1)]) { _, _, _, _ in code(.dim) }
            l.face([at(0), at(1), mid(1), mid(3)]) { _, _, _, _ in code(.bright) }
        } else {
            l.face([at(1), at(2), mid(2), mid(0)]) { _, _, _, _ in code(.dim) }
            l.face([at(3), at(0), mid(0), mid(2)]) { _, _, _, _ in code(.bright) }
            l.face([at(0), at(1), mid(0)]) { _, _, _, _ in code(.wall) }
        }
    }

    /// The clock tower, taller than everything else.
    private mutating func tower(_ x: Double, _ z: Double, _ id: Int) {
        let o = rect(x, z, 11, 11)
        func code(_ p: Part) -> UInt32 { UInt32(id) * 8 + p.rawValue }
        l.block(o, 0, 34, top: { _, _, _, _ in code(.wall) }) { _, u, v, _, _ in code(hypot(u - 0.5, (v - 0.82) * 3.1) < 0.30 ? .lamp : u < 0.1 || u > 0.9 ? .ink : .wall) }
        for (a, b, p) in [(1, 2, Part.dim), (3, 0, .dim), (0, 1, .bright)] { l.face([(o[a].0, 34, o[a].1), (o[b].0, 34, o[b].1), (x, 50, z)]) { _, _, _, _ in code(p) } }
    }

    /// Turns the codes into dots: big along the edge of a roof, small for its tiles, nothing for the walls.
    private mutating func ink() {
        let w = cols, h = rows
        size = Array(repeating: 0, count: w * h)
        func code(_ c: Int, _ r: Int) -> UInt32 { c < 0 || r < 0 || c >= w || r >= h ? 0 : l.p[c, r] & 0xFFFFFF }
        for r in 0..<h { for c in 0..<w {
            let me = code(c, r), part = Part(rawValue: me % 8)!, near = l.depth[r * w + c] < 230, far = l.depth[r * w + c] > 235
            var dot: UInt8 = 0
            switch part {
            case .dash, .ink: dot = 1
            case .lamp: dot = 2
            case .bright, .dim:
                let above = code(c, r + 1), below = code(c, r - 1)
                let edge = above != me || below / 8 != me / 8 || below % 8 == Part.wall.rawValue || code(c - 1, r) / 8 != me / 8 || code(c + 1, r) / 8 != me / 8
                if far { dot = above / 8 != me / 8 ? 1 : 0; break } // only the ridges
                dot = edge ? (near && (part == .bright || above / 8 != me / 8) ? 2 : 1) : part == .bright && (c + r) % 2 == 0 ? 1 : 0
            case .wall: dot = near && r % 2 == 0 && (code(c - 1, r) / 8 != me / 8 || code(c + 1, r) / 8 != me / 8) ? 1 : 0
            case .none: dot = 0
            }
            size[r * w + c] = dot
        } }
    }

    /// Far: one pale line of hills.
    private mutating func hills() {
        for c in 0..<cols {
            let u = Double(c) / Double(rows), r = Int(l.hor + Double(rows) * (0.10 * rough(u * 1.5 + 2, 1, 61) - 0.02))
            if r >= 0, r < rows { size[r * cols + c] = 1; l.depth[r * cols + c] = 900 }
        }
    }

    /// Near: the tiles of your own roof, right below the attic window, and its chimney.
    private mutating func attic() {
        let k = Double(rows) / 130
        for c in 0..<cols {
            let top = Int(k * (8 + 12 * Double(c) / Double(cols)))
            for r in 0..<min(rows, top + 2) {
                let down = top - r, row = down / 4
                size[r * cols + c] = down < 0 ? 0 : down % 4 == 0 ? 2 : (c + row % 2 * 4) % 8 == 0 || (c + down) % 2 == 0 ? 1 : 0
                l.depth[r * cols + c] = 1
            }
        }
        let left = Int(0.87 * Double(cols)), wide = max(4, Int(11 * k)), high = Int(k * 38), rim = high - max(2, Int(3 * k))
        for c in left - 2...left + wide + 2 { for r in Int(k * 17)..<max(Int(k * 17), min(rows, high + 2)) where c >= 0 && c < cols {
            let wider = r >= rim ? 1 : 0, a = left - wider, b = left + wide + wider
            size[r * cols + c] = r > high || c < a || c > b ? 0 : r == high || r == rim || c == a || c == b ? 2 : r % 3 == 0 || (c + r / 3 * 2) % 4 == 0 ? 1 : 0
            l.depth[r * cols + c] = 1
        } }
    }
}
