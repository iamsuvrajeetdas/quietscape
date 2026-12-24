import AppKit

let snowVivid = Theme(
    id: "blue-hour", name: "Snow Vivid", icon: "snowflake",
    mood: "Evening snow over Bir, seen from Billing",
    ground: rgb(12, 24, 40),
    ink: rgb(150, 190, 215),
    animation: { Cycle(Billing($0.size).l.p) },
    mascot: nil,
    bar: sneezingSnowman,
    vivid: true)

/// The valley of Bir in the Himalaya, from the side of the peak above it, where the paragliders start. Only the falling snow moves.
struct Billing {
    static let sky = Shades(0xd6b896, 0xb9aca0, 0x97a0a6, 0x768d9f, 0x5b7892, 0x4d6c8b, 0x3a5876, 0x2c4661, 0x21374e, 0x19293d, 0x121d2d)
    static let snow = [Shades(0x14243a, 0x1c3049, 0x28415d, 0x385573, 0x4d6c8a, 0x6785a0, 0x86a0b5, 0xa9bbc6, 0xcfcfc6),
                       Shades(0x2b435e, 0x395571, 0x4b6a86, 0x63829b, 0x7f9aae, 0x9fb2bf, 0xc0c4c2),
                       Shades(0x4a6783, 0x5d7a94, 0x748fa5, 0x8ea4b4, 0xabb6bb)]
    static let needles = [Shades(0x081621, 0x0d202c, 0x142d38, 0x1f3f48), Shades(0x18303f, 0x213e4d, 0x2e4f5d), Shades(0x37546a, 0x456478, 0x557487)]
    static let water = Shades(0x0f2234, 0x1a3348, 0x2a4a61)
    static let wall = Shades(0x1b1820, 0x2e2529, 0x4a3733, 0x6b4f42)
    static let red = Shades(0x3a1820, 0x5e262a, 0x823a35)
    static let gold = Shades(0x7a5526, 0xb98238, 0xe8b85a)
    static let lamp = Shades(0xd97f34, 0xffb653, 0xffe3a0)
    static let flags = [0x3d6a9c, 0xb9c4c6, 0x9c3b3b, 0x3f7a5a, 0xc99a3f] as [UInt32]
    static let flake = Shades(0x33506c, 0x4c6b85, 0x68869d, 0x869fb1, 0xa5b8c4, 0xc4d0d5, 0xe0e6e6, 0xf6f8f6)
    static let list = Shades(0, 1, 2)
    static let half = Shades(0, 1)
    static let glow = Shades(0x5d6a78, 0x8a8076, 0xb99a72, 0xe0bd84)
    static func mist(_ x: Double, _ z: Double) -> Double { 0.55 * smooth(0.52, 0.74, rough(x / 420, z / 170, 91)) * smooth(520, 900, z) }
    static let shrine = (river(500) - 78, 500.0)
    static let view = Camera(x: -250, z: 40, eye: 290, yaw: 0.50, horizon: 0.76, focal: 1.0)
    static let light = (x: -0.62, y: 0.42, z: 0.66) // the last light, low from the left ahead

    var l: Land
    var frame: [Bool] = []
    private var homes: [(Double, Double)] = []

    static func river(_ z: Double) -> Double { 20 + 62 * sin(z / 150 + 0.4) + 34 * sin(z / 330 + 1.9) + 0.05 * z }

    /// Your peak at the back, a spur on each side, the valley floor with its stream, and hills far away.
    static func height(_ x: Double, _ z: Double) -> Double {
        let mid = river(z), off = x - mid, a = abs(off)
        let open = 95 + z * 0.13                                                  // half the width of the valley floor
        let side = max(0, a - open), wall = off < 0 ? 0.62 : 0.52
        var y = side * wall / (1 + side / 520)                                    // the slopes on both sides
        y += (rough(x / 210 + 5, z / 210, 7) - 0.5) * min(150, side * 0.55)        // ribs and gullies
        y += (5 * (rough(x / 60, z / 60, 9) - 0.5) + 2.2 * (noise(x / 13, z / 13, 10) - 0.5)) * smooth(0, 60, side) + 3 * noise(x / 170, z / 170, 12)
        y += 250 * exp(-pow(max(0, z + 40) / 150, 1.5)) * exp(-pow(x / 420, 2))      // the mountain under your feet
        y -= 4.5 * exp(-pow(off / 7, 2))                                          // the stream
        y -= max(0, z - 1100) * 0.02
        let far = smooth(1500, 2700, z)                                           // hills towards the plains
        y = y * (1 - far) + far * (60 + 420 * pow(rough(x / 900 + 3, z / 1100, 15), 1.9) + (z - 1500) * 0.02)
        return y
    }

    init(_ size: CGSize) {
        l = Land(size, Billing.view)
        for n in 0..<60 {
            let z = 400 + 380 * noise(Double(n) * 1.91, 2, 41), side = n % 3 == 0 ? -1.0 : 1.0
            let x = Billing.river(z) + side * (26 + 92 * noise(Double(n) * 2.3, 4, 42))
            if homes.contains(where: { hypot($0.0 - x, $0.1 - z) < 21 }) || hypot(x - Billing.shrine.0, z - Billing.shrine.1) < 46 { continue }
            homes.append((x, z))
        }
        sky()
        ground()
        things()
        close()
        falling()
    }

    private mutating func sky() {
        for y in 0..<l.p.h { for x in 0..<l.p.w {
            let up = (Double(y) - l.hor) / l.H, u = Double(x) / l.H, side = Double(x) / l.W - 0.36
            let bank = rough(u * 1.3 + 0.6 * noise(u * 3, up * 6, 3), up * 7, 5) - 0.5
            let t = 0.03 + 1.75 * pow(max(0, up), 0.80) + 0.16 * abs(side) - 0.75 * bank * min(0.5, 0.12 + up * 1.4)
            l.p[x, y] = Billing.sky.at(t, x, y)
        } }
    }

    static func haze(_ d: Double) -> Double { min(1, max(0, (d - 260) / 1500)) }

    private mutating func ground() {
        let L = Billing.light
        l.ground(near: 3, far: 5200, height: { (Billing.height($0, $1), 0) }) { p, s in
            let n = 1 / sqrt(1 + s.gx * s.gx + s.gz * s.gz), lit = (L.y - s.gx * L.x - s.gz * L.z) * n
            let off = s.x - Billing.river(s.z), haze = Billing.haze(s.depth)
            if abs(off) < 4.2 + 2 * noise(s.z / 30, 1, 19), s.z < 2100, s.z > 120 { p[s.px, s.py] = Billing.water.at(0.15 + 0.6 * haze + 0.3 * noise(s.x / 6, s.z / 14, 20), s.px, s.py); return }
            var t = 0.20 + 0.54 * lit + 0.10 * (rough(s.x / 34, s.z / 34, 21) - 0.5)
            // Snowed-in fields in steps on the valley floor, and lamplight around the houses.
            let floor = (1 - smooth(70, 150, abs(off) - s.z * 0.10)) * (1 - smooth(420, 1000, s.z))
            if s.z > 180, floor > 0.05 {
                let field = s.z / 34 + 0.35 * sin(s.x / 47) + 0.9 * noise(s.x / 90, s.z / 90, 23), row = field.rounded(.down), edge = field - row
                let across = (s.x + 40 * noise(row, 1, 24)) / 58, gap = across - across.rounded(.down)
                if edge < 0.075 || gap < 0.035 { t -= 0.20 * floor } else if edge < 0.16 { t += 0.10 * floor }
                t += 0.09 * floor * (noise(row * 3.7, across.rounded(.down) * 2.3, 25) - 0.5)
            }
            t += 0.10 * haze
            if s.z > 1500 { t = 0.20 + 0.75 * lit + 0.25 * (rough(s.x / 130, s.z / 200, 27) - 0.5) }
            let k = Int(Billing.list.at(haze + Billing.mist(s.x, s.z), s.px + 1, s.py + 2))
            let warm = homes.reduce(0.0) { max($0, 1 - hypot(s.x - $1.0, (s.z - $1.1 + 7) * 0.8) / 19) }
            if warm > 0, Billing.half.at(warm * 1.5, s.px, s.py) == 1 { p[s.px, s.py] = Billing.glow.at(warm, s.px, s.py); return }
            p[s.px, s.py] = Billing.snow[k].at(t, s.px, s.py)
        }
    }

    private static func isForest(_ x: Double, _ z: Double, _ y: Double) -> Double {
        let a = abs(x - river(z)) - (95 + z * 0.13)
        return smooth(-30, 40, a) * smooth(0.30, 0.46, rough(x / 120, z / 120, 31)) + 0.10 * smooth(0.62, 0.7, noise(x / 40, z / 40, 33))
    }

    private mutating func things() {
        var list: [(d: Double, x: Double, z: Double, kind: Int, seed: Int)] = []
        let step = 13.0
        for i in -75...75 { for j in 3...130 {
            let n = i * 200 + j, r1 = noise(Double(i) * 1.7, Double(j) * 1.3, 35), r2 = noise(Double(i) * 1.3 + 9, Double(j) * 1.9, 36)
            let x = (Double(i) + r1 - 0.5) * step * (1 + Double(j) / 130), z = Double(j) * step + r2 * step
            let q = l.spot(x, 0, z)
            guard q.d > 95, q.x > -40, q.x < l.W + 40 else { continue }
            if z < 250, abs(x) < 34 + z * 0.55 { continue } // the open meadow you stand on
            if Billing.isForest(x, z, 0) > 0.25 + 0.7 * noise(Double(n) * 0.77, 5, 37) { list.append((q.d, x, z, 0, n)) }
        } }
        // Bir: houses on both sides of the stream, and the monastery.
        let (mx, mz) = Billing.shrine, homes = homes
        list.removeAll { t in hypot(t.x - mx, t.z - mz) < 44 || homes.contains { hypot($0.0 - t.x, $0.1 - t.z) < 15 } }
        for (n, h) in homes.enumerated() { list.append((l.spot(h.0, 0, h.1).d, h.0, h.1, 1, n)) }
        list.append((l.spot(mx, 0, mz).d, mx, mz, 2, 0))
        for t in list.sorted(by: { $0.d > $1.d }) {
            let y = Billing.height(t.x, t.z)
            switch t.kind { case 0: tree(t.x, y, t.z, 20 + 13 * noise(Double(t.seed) * 1.3, 7, 38), t.seed); case 1: house(t.x, y, t.z, t.seed); default: monastery(t.x, y, t.z) }
        }
    }

    mutating func tree(_ x: Double, _ y: Double, _ z: Double, _ tall: Double, _ seed: Int) {
        let q = l.spot(x, y - 1, z), t = tall * l.f / q.d, haze = Billing.haze(q.d)
        guard q.x > -t, q.x < l.W + t, q.y > -t, q.y < l.H, t > 1.5 else { return }
        let half = t * 0.21, layers = max(3, min(13, t / 6.5)), k = Int(Billing.list.at(haze, seed & 3, seed >> 2 & 3))
        for j in 0..<max(2, Int(t)) {
            let v = Double(j) / t, py = Int(q.y) + j
            for i in Int(-half - 1)...Int(half + 1) {
                let u = Double(i) / max(1, half), w = noise(Double(i) * 0.8 + 50, Double(j) * 0.35, seed) - 0.5
                let place = v * layers + abs(u) * 0.75 + w * 0.5, part = place - place.rounded(.down)
                let reach = pow(1 - v, 0.86) * (1.08 - 0.42 * part) + w * 0.14
                if abs(u) > reach || (v > 0.96 && i != 0) { continue }
                let px = Int(q.x) + i, side = 0.5 - 0.42 * u + 0.4 * w
                let white = part < 0.40 + 0.2 * w && v > 0.05
                l.dot(px, py, q.d - 1, white ? Billing.snow[k].at(0.18 + 0.50 * side + 0.16 * v, px, py) : Billing.needles[k].at(0.75 * side - 0.35 * (part - 0.5), px, py))
            }
        }
    }

    private mutating func house(_ x: Double, _ y: Double, _ z: Double, _ n: Int) {
        let r = noise(Double(n), 3, 43), w = 11 + 5 * r, d = 8 + 3 * r, h = 6 + 3 * noise(Double(n), 5, 44), turn = (noise(Double(n), 7, 45) - 0.5) * 0.7
        let k = Billing.haze(l.spot(x, y, z).d) > 0.3 ? 1 : 0, o = rect(x, z, w, d, turn: turn)
        l.block(o, y - 3, y + h, top: { _, _, a, b in Billing.snow[k].at(0.7, a, b) }) { a, u, v, px, py in
            let lamp = v > 0.42 && v < 0.80 && (u * 3.0).truncatingRemainder(dividingBy: 1) > 0.36 && (u * 3.0).truncatingRemainder(dividingBy: 1) < 0.72 && noise(Double(n), (u * 3).rounded(.down), 46) > 0.36
            return lamp ? Billing.lamp.at(0.55 + 0.3 * v, px, py) : Billing.wall.at(0.45 + 0.35 * cos(a - 2.3), px, py)
        }
        // A pitched roof under snow.
        let m0 = ((o[0].0 + o[3].0) / 2, (o[0].1 + o[3].1) / 2), m1 = ((o[1].0 + o[2].0) / 2, (o[1].1 + o[2].1) / 2), t = y + h + 3.6, e = y + h - 0.4
        l.face([(o[3].0, e, o[3].1), (o[2].0, e, o[2].1), (m1.0, t, m1.1), (m0.0, t, m0.1)]) { _, _, a, b in Billing.snow[k].at(0.62, a, b) }
        l.face([(o[0].0, e, o[0].1), (o[1].0, e, o[1].1), (m1.0, t, m1.1), (m0.0, t, m0.1)]) { _, v, a, b in Billing.snow[k].at(0.80 + 0.12 * v, a, b) }
    }

    /// The small thing to find: a monastery with a golden roof.
    private mutating func monastery(_ x: Double, _ y: Double, _ z: Double) {
        func tier(_ w: Double, _ d: Double, _ a: Double, _ b: Double, _ s: Shades) {
            l.block(rect(x, z, w, d), y + a, y + b, top: { _, _, i, j in Billing.snow[0].at(0.80, i, j) }) { _, u, v, i, j in
                let c = (u * 7).truncatingRemainder(dividingBy: 1)
                return v > 0.86 ? Billing.gold.at(0.4, i, j) : v > 0.25 && v < 0.7 && c > 0.3 && c < 0.72 ? Billing.lamp.at(0.35 + 0.5 * v, i, j) : s.at(0.75 - 0.3 * u, i, j)
            }
        }
        tier(46, 26, -4, 9, Billing.red); tier(32, 18, 9, 17, Billing.wall); tier(18, 11, 17, 23, Billing.red)
        let o = rect(x, z, 24, 16), tip = (x, y + 32, z)
        for i in [2, 3, 1, 0] { let a = o[i], b = o[(i + 1) % 4]; l.face([(a.0, y + 22, a.1), (b.0, y + 22, b.1), tip]) { u, v, px, py in Billing.gold.at(i == 0 ? 0.55 + 0.4 * v - 0.3 * abs(u - 0.4) : 0.2, px, py) } }
        let q = l.spot(x, y + 32, z); for j in 0..<max(2, Int(5 * l.f / q.d)) { l.dot(Int(q.x), Int(q.y) + j, q.d - 2, Billing.gold.at(1, 0, 0)) }
    }

    /// Where you stand: prayer flags on a line, firs close by, and shaded snow at your feet.
    private mutating func close() {
        let W = l.W, H = l.H, unit = l.unit, n = l.p.w * l.p.h
        func all() -> [UInt32] { (0..<n).map { l.p[$0 % l.p.w, $0 / l.p.w] } }
        let before = all()
        l.depth = [Float](repeating: 1e9, count: n)
        for x in 0..<l.p.w {
            let u = Double(x) / W, bend = pow(max(0, 0.75 - u) * 1.2, 1.7) * 1.7
            let edge = H * (0.045 + 0.13 * bend) + 7 * unit * rough(Double(x) / (26 * unit), 1, 61)
            for y in 0..<max(0, min(l.p.h, Int(edge))) {
                let down = (edge - Double(y)) / (30 * unit)
                l.p[x, y] = Billing.snow[0].at(0.27 - 0.42 * down + 0.18 * (rough(Double(x) / (18 * unit), Double(y) / (5 * unit), 63) - 0.5), x, y)
            }
        }
        func fir(_ u: Double, _ foot: Double, _ tall: Double, _ seed: Int) {
            let q = (x: u * W, y: foot * H), t = tall * H, half = t * 0.21, layers = 13.0
            for j in 0..<Int(t) { let v = Double(j) / t; for i in Int(-half - 2)...Int(half + 2) {
                let a = Double(i) / half, w = noise(Double(i) * 0.8 + 50, Double(j) * 0.4, seed) - 0.5, big = noise(Double(i) * 0.13 + 9, Double(j) * 0.16, seed + 7) - 0.5
                let place = v * layers + abs(a) * 0.55 + big * 1.9 + w * 0.5, part = place - place.rounded(.down), reach = pow(1 - v, 0.86) * (1.08 - 0.40 * part) + w * 0.18
                if abs(a) > reach || (v > 0.985 && i != 0) { continue }
                let x = Int(q.x) + i, y = Int(q.y) + j
                l.p[x, y] = part < 0.26 + 0.3 * w + 0.25 * big ? Billing.snow[0].at(0.34 - 0.20 * a + 0.12 * v + 0.2 * w, x, y) : Billing.needles[0].at(0.42 - 0.35 * a + 0.5 * w - 0.35 * (part - 0.5), x, y)
            } }
        }
        func line(_ a: (Double, Double), _ b: (Double, Double), _ sag: Double, _ size: Double) {
            let long = hypot((b.0 - a.0) * W, (b.1 - a.1) * H), count = max(4, Int(long / (size * 1.45 * unit)))
            func at(_ t: Double) -> (Double, Double) { ((a.0 + (b.0 - a.0) * t) * W, (a.1 + (b.1 - a.1) * t - 4 * sag * t * (1 - t)) * H) }
            for k in 0..<count {
                let t = (Double(k) + 0.25) / Double(count), (x, y) = at(t), s = size * unit * (1.05 - 0.35 * t), color = Billing.flags[k % 5], lean = 0.25 * sin(Double(k) * 1.3)
                for j in 0..<Int(s) { for i in 0..<Int(s * 0.82) {
                    let shade = (color & 0xFEFEFE) >> 1, px = Int(x + Double(i) + lean * Double(j)), py = Int(y) - 1 - j
                    l.p[px, py] = (Double(i) / s + 0.35 * Double(j) / s) > 0.62 && ((px ^ py) & 1 == 0 || Double(i) / s > 0.66) ? shade : color
                } }
            }
            for i in 0...Int(long * 1.4) { let (x, y) = at(Double(i) / (long * 1.4)); l.p[Int(x), Int(y)] = Billing.wall.at(0.3, 0, 0) }
        }
        func pole(_ u: Double, _ a: Double, _ b: Double) { for y in Int(a * H)..<Int(b * H) { for i in 0..<max(2, Int(3 * unit)) { l.p[Int(u * W) + i, y] = Billing.wall.at(0.75 - 0.3 * Double(i), Int(u * W) + i, y) } } }
        fir(0.05, 0.02, 0.50, 71); fir(0.145, -0.03, 0.33, 72); fir(0.985, -0.12, 0.40, 73)
        pole(0.25, 0.08, 0.36); line((0.252, 0.355), (0.40, 0.03), 0.02, 11); line((0.252, 0.355), (-0.02, 0.40), 0.04, 11)
        frame = zip(before, all()).map { $0 != $1 }
    }

    private mutating func falling() {
        let steps = Cycle.steps, w = l.p.w, h = l.p.h
        for (size, pace, share, seed) in [(1, 1, 0.08, 81), (2, 2, 0.045, 82), (3, 3, 0.03, 83)] {
            let run = pace * steps, count = Int(Double(w * h) / Double(run) * share * 2)
            for n in 0..<count {
                let r = { (k: Double) in noise(Double(n), k, seed) }
                let x0 = r(1) * l.W, y0 = (r(2) * 1.1) * l.H, start = Int(r(3) * 997)
                for k in 0..<steps {
                    let y = y0 - Double(k * pace), x = x0 + 5 * l.unit * sin(y / (23 * l.unit) + r(4) * 6)
                    for j in 0..<size { for i in 0..<size where size < 3 || i == 1 || j == 1 {
                        let px = Int(x) + i, py = Int(y) + j
                        if px < w, py < h, px >= 0, py >= 0, !frame[py * w + px] { l.p.fall(px, py, step: start + k, Billing.flake) }
                    } }
                }
            }
        }
    }
}
