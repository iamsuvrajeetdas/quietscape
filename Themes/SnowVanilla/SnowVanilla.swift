import AppKit

let snowVanilla = Theme(
    id: "first-snow", name: "Snow Vanilla", icon: "snowflake",
    mood: "A quiet evening above a snowy valley",
    ground: rgb(20, 27, 40),
    ink: rgb(104, 118, 138),
    animation: { DottedBilling($0) },
    mascot: .owl,
    bar: snowballFight)

/// The view from Billing in the dotted style: one ink, the same place and the same camera as the vivid one.
final class DottedBilling: Moving {
    let layer = CALayer()
    private(set) var ground: CGFloat = 0
    private var snow = Snow(cols: 1, rows: 1, land: [0])
    private let small: CGImage, big: CGImage
    private var flakes: [CALayer] = []
    private let groups = (0..<Snow.groupCount).map { _ in CALayer() }
    private var land: [Int] = [] // where a flake disappears into the snow at your feet
    private var size: [CGFloat], fade: [CGFloat], near: [Bool]
    private let cols: Int, rows: Int

    private func set(_ c: Int, _ r: Int, _ s: CGFloat, _ f: Double) {
        guard c >= 0, c < cols, r >= 0, r < rows else { return }
        size[r * cols + c] = s; fade[r * cols + c] = CGFloat(min(1, f))
    }

    init(_ stage: Stage) {
        cols = max(1, stage.cols); rows = max(1, stage.rows) // a screen saver can start before it has a size
        small = stage.dots.small; big = stage.dots.big
        size = Array(repeating: 0, count: cols * rows); fade = Array(repeating: 1, count: cols * rows); near = Array(repeating: false, count: cols * rows)
        var l = Land(CGSize(width: cols, height: rows), Billing.view, side: 1)
        let k = Double(rows) / 130
        func dim(_ d: Double) -> Double { 1.0 - 0.62 * smooth(250, 1900, d) }
        l.ground(near: 3, far: 5600, height: { (Billing.height($0, $1), 0) }) { _, s in
            let L = Billing.light, n = 1 / sqrt(1 + s.gx * s.gx + s.gz * s.gz), lit = (L.y - s.gx * L.x - s.gz * L.z) * n
            let pattern = [0.1, 0.6, 0.85, 0.35][(s.px & 1) + 2 * (s.py & 1)]
            let off = s.x - Billing.river(s.z), slope = hypot(s.gx, s.gz)
            if abs(off) < 5 + s.depth * 0.004, s.z > 100, s.z < 1900 { self.set(s.px, s.py, 0, -1); return }
            var dot: CGFloat = 0
            if slope > 0.16 || s.z > 1400 { dot = s.z > 1400 && (lit - 0.36) * 1.5 > pattern ? smallDot : 0 }
            else if s.z < 640 { // the edges of the snowed-in fields
                let field = s.z / 44 + 0.35 * sin(s.x / 47) + 0.9 * noise(s.x / 90, s.z / 90, 23), row = field.rounded(.down), across = (s.x + 40 * noise(row, 1, 24)) / 70
                if field - row < 0.03 + s.depth / 5200 || across - across.rounded(.down) < 0.012 + s.depth / 15000 { dot = smallDot }
            }
            self.set(s.px, s.py, dot, dim(s.depth) * 0.85)
        }
        // Outlines: a crest wherever something much farther away starts above it.
        let depth = l.depth
        for r in 0..<rows - 1 { for c in 0..<cols {
            let a = Double(depth[r * cols + c]), b = Double(depth[(r + 1) * cols + c])
            if a < 1e8, b > a * 1.22 + 25 { set(c, r, bigDot, dim(a)) }
        } }
        // Both banks of the stream.
        let wet = (0..<rows * cols).filter { fade[$0] == -1 }
        for i in wet { let c = i % cols; if c > 0, fade[i - 1] != -1 { size[i - 1] = bigDot; fade[i - 1] = CGFloat(dim(Double(depth[i]))) }; if c < cols - 1, fade[i + 1] != -1 { size[i + 1] = smallDot; fade[i + 1] = CGFloat(dim(Double(depth[i]))) } }
        for i in wet { fade[i] = 1 }
        things(&l, k, dim)
        close(k, stage)
        snow = Snow(cols: cols, rows: rows, land: land)
        let w = CGFloat(cols) * cell, h = CGFloat(rows) * cell
        layer.anchorPoint = .zero
        layer.frame = CGRect(x: 0, y: 0, width: w, height: h)
        layer.contents = image(w, h, stage.scale) { g in
            for r in 0..<rows { for c in 0..<cols where size[r * cols + c] > 0 { g.dot((CGFloat(c) + 0.5) * cell, (CGFloat(r) + 0.5) * cell, size[r * cols + c], stage.dots.ink.copy(alpha: fade[r * cols + c])!) } }
        }
        size = []; fade = []; near = [] // only needed to draw it
        for g in groups { g.anchorPoint = .zero; layer.addSublayer(g) }
        for i in snow.flakes.indices {
            let l = CALayer()
            l.bounds.size = CGSize(width: cell, height: cell)
            l.anchorPoint = .zero
            l.contentsScale = stage.scale
            groups[Snow.group(i)].addSublayer(l)
            flakes.append(l)
            place(i)
        }
    }

    func tick() {
        let change = snow.step()
        for g in change.dropped {
            groups[g].position.y -= cell
            if groups[g].position.y < -100_000 { // start over before the numbers get too large to place dots exactly
                groups[g].position.y = 0
                snow.flakes.indices.filter { Snow.group($0) == g }.forEach(place)
            }
        }
        change.jumped.forEach(place)
    }

    /// Swaps between two shared pictures, so nothing is redrawn or copied to the graphics chip.
    private func place(_ i: Int) {
        let f = snow.flakes[i], picture = f.big ? big : small
        if (flakes[i].contents as AnyObject?) !== picture { flakes[i].contents = picture }
        flakes[i].position = CGPoint(x: CGFloat(f.col) * cell, y: CGFloat(f.row) * cell - groups[Snow.group(i)].position.y)
    }

    /// Exact, to the last bit: this catches a flake that is off by a hair, not only one that is lost.
    var inStep: Bool {
        snow.flakes.indices.allSatisfy { i in
            let f = snow.flakes[i], p = flakes[i].position, g = groups[Snow.group(i)].position
            return p.x + g.x == CGFloat(f.col) * cell && p.y + g.y == CGFloat(f.row) * cell && flakes[i].contents as AnyObject? === (f.big ? big : small)
        }
    }

    // MARK: the still picture

    private func fir(_ x: Double, _ foot: Double, _ tall: Double, _ f: Double, mark: Bool = false) {
        let half = tall * 0.30, tiers = max(2, (tall / 5).rounded())
        for j in 0..<max(2, Int(tall)) {
            let v = Double(j) / tall, p = v * tiers, part = p - p.rounded(.down), reach = max(0, half * (1 - v * 0.96) * (1.25 - 0.85 * part) + 0.2), c0 = Int(x), r = Int(foot) + j
            for i in -Int(reach) - 1...Int(reach) + 1 {
                let inside = abs(Double(i)) <= reach
                if !inside { set(c0 + i, r, 0, 1); continue }
                let edge = abs(Double(i)) > reach - 1, light = i <= 0
                set(c0 + i, r, part < 1 / max(2, tall / tiers) && j > 0 ? 0 : edge && light || j >= Int(tall) - 2 ? bigDot : light || edge || (i + j) % 2 == 0 ? smallDot : 0, f)
                if mark, c0 + i >= 0, c0 + i < cols, r >= 0, r < rows { near[r * cols + c0 + i] = true }
            }
        }
    }

    private func things(_ l: inout Land, _ k: Double, _ dim: (Double) -> Double) {
        var list: [(d: Double, x: Double, z: Double, kind: Int, n: Int)] = []
        for i in -32...32 { for j in 3...26 {
            let n = i * 200 + j, x = (Double(i) + noise(Double(n), 1, 35) - 0.5) * 44 * (1 + Double(j) / 22), z = Double(j) * 47 + 47 * noise(Double(n), 2, 36), q = l.spot(x, 0, z)
            guard q.d > 130, q.x > -10, q.x < l.W + 10 else { continue }
            let a = abs(x - Billing.river(z)) - (95 + z * 0.13)
            if z < 250, abs(x) < 34 + z * 0.55 { continue }
            if smooth(-20, 40, a) * smooth(0.28, 0.44, rough(x / 120, z / 120, 31)) > 0.10 + 0.5 * noise(Double(n) * 0.77, 5, 37) { list.append((q.d, x, z, 0, n)) }
        } }
        for n in 0..<26 {
            let z = 400 + 330 * noise(Double(n) * 1.91, 2, 41), x = Billing.river(z) + (n % 3 == 0 ? -1.0 : 1.0) * (32 + 88 * noise(Double(n) * 2.3, 4, 42))
            if hypot(x - Billing.shrine.0, z - Billing.shrine.1) < 60 || list.contains(where: { $0.kind == 1 && hypot($0.x - x, $0.z - z) < 38 }) { continue }
            list.append((l.spot(x, 0, z).d, x, z, 1, n))
        }
        list.append((l.spot(Billing.shrine.0, 0, Billing.shrine.1).d, Billing.shrine.0, Billing.shrine.1, 2, 0))
        for t in list.sorted(by: { $0.d > $1.d }) {
            let y = Billing.height(t.x, t.z), q = l.spot(t.x, y, t.z), c = Int(q.x), r = Int(q.y)
            guard c > 0, c < cols, r > 0, r < rows, Double(l.depth[r * cols + c]) > t.d - 40 else { continue }
            switch t.kind {
            case 0: fir(q.x, q.y, max(4, 52 * l.f / q.d * (0.8 + 0.4 * noise(Double(t.n), 7, 38))), dim(q.d) * 0.9)
            case 1: // a roof under snow, and a lit window
                let w = max(2, Int(9 * l.f / q.d))
                for j in 0..<w + 2 { for i in -w - 1...w + 1 { set(c + i, r + j, 0, 1) } }
                for j in 0...w { for i in -(w - j)...(w - j) { set(c + i, r + 1 + (w + 1) / 2 + j, j == 0 || abs(i) == w - j ? bigDot : smallDot, 1) } }
                for j in 0..<(w + 1) / 2 + 1 { set(c - w + 1, r + j, smallDot, 1); set(c + w - 1, r + j, smallDot, 1) }
                set(c, r + (w + 1) / 2 - 1, bigDot, 1)
            default:
                let u = l.f / q.d
                for (w, a, b) in [(25.0, 0.0, 9.0), (17, 9, 17), (10, 17, 23)] { let h = Int(w * u); for j in Int(a * u)..<Int(b * u) + 1 { for i in -h - 1...h + 1 { set(c + i, r + j, abs(i) > h ? 0 : j == Int(b * u) ? bigDot : i % 2 == 0 ? bigDot : 0, 1) } } }
                for j in 0..<Int(10 * u) { let h = Int((10 * u - Double(j)) * 0.9); for i in -h...h { set(c + i, r + Int(23 * u) + 1 + j, abs(i) == h ? bigDot : smallDot, 1) } }
            }
        }
    }

    /// Where you stand: the snowy top, with firs and a line of prayer flags. The character looks down from it.
    private func close(_ k: Double, _ stage: Stage) {
        let floor = max(7 * k, Double(stage.dock / cell) + 3) // the character stands above the Dock
        func edge(_ u: Double) -> Double {
            floor + k * (27 * pow(max(0, u - 0.30) / 0.7, 1.6) + 0.8 * sin(u * 31))
        }
        let foot = Int(edge(Double(stage.stand) / Double(cols)).rounded())
        for c in 0..<cols {
            let top = abs(c - stage.stand) < 4 ? foot : Int(edge(Double(c) / Double(cols)).rounded())
            for r in 0..<min(rows, top + 2) { set(c, r, r > top - 1 ? 0 : r == top - 1 || noise(Double(c) * 1.7, Double(r) * 1.9, 97) < exp(-Double(top - 1 - r) * 0.22) ? bigDot : smallDot, 1); near[r * cols + c] = true }
            land.append(min(rows - 1, max(0, top)))
        }
        ground = CGFloat(foot) * cell
        let W = Double(cols)
        for (u, t) in [(0.985, 46.0), (0.93, 30.0)] { fir(u * W, edge(u) - 3, t * k, 1, mark: true) }
        // The flags run from a pole beside the character down past the edge.
        let pole = 0.66, base = edge(pole) - 1, high = base + 24 * k, to = 0.50
        for r in Int(base)..<Int(high) { set(Int(pole * W), r, bigDot, 1); set(Int(pole * W) - 1, r, 0, 1); set(Int(pole * W) + 1, r, 0, 1) }
        for i in 0...Int((pole - to) * W) {
            let t = Double(i) / ((pole - to) * W), r = Int(high - 1 + (edge(to) - high) * t - 7 * k * 4 * t * (1 - t) * 0.6), c = Int(pole * W) - i
            for j in -5...1 { if near[max(0, min(rows - 1, r + j)) * cols + c] == false { set(c, r + j, 0, 1) } }
            if i % 5 < 3 { for j in 1...3 { set(c, r - j, (i / 5) % 2 == 0 ? bigDot : smallDot, 1) } } else { set(c, r, smallDot, 1) }
        }
    }
}
