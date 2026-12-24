import AppKit

let riceTerraces = Theme(
    id: "rice-terraces", name: "Rice Terraces Vivid", icon: "mountain.2",
    mood: "Evening light on a valley of flooded fields",
    ground: rgb(12, 24, 28),
    ink: rgb(190, 200, 150),
    animation: { Cycle(Terraces($0.size).l.p, Terraces.water) },
    mascot: nil,
    bar: frogAndFirefly,
    vivid: true)

/// Flooded rice terraces after rain, straight down from the top of the valley. Only the water moves.
private struct Terraces {
    static let sky = Shades(0xe3cd9f, 0xc6c4a4, 0x9db5ab, 0x769da2, 0x578493, 0x406c81, 0x30576f, 0x24455c, 0x1b354a, 0x142839, 0x0f1e2c)
    static let water = Shades(0xd8cfa6, 0xb2bfa8, 0x8bacaa, 0x6896a0, 0x4c7f90, 0x39697d, 0x2b5569, 0x204356, 0x183444, 0x112734)
    static let grass = [Shades(0x08191a, 0x0e261e, 0x163625, 0x214a2b, 0x336132, 0x4e7a3c, 0x75954a, 0xa3ab5c),
                        Shades(0x163234, 0x1e4239, 0x2a5641, 0x3c6c4b, 0x578357, 0x7a9a67),
                        Shades(0x2f5558, 0x3e685f, 0x537c69, 0x6d9178, 0x8ba58a)]
    static let ripe = Shades(0x3c4022, 0x5b582b, 0x7f7437, 0xa59148, 0xc4ad63)
    static let roof = Shades(0x1d1a1a, 0x352a22, 0x55402c, 0x7a5d3b, 0xa07f51)
    static let lamp = Shades(0xe08a38, 0xffbf5a, 0xffe7a8)
    static let dark = Shades(0x050f10, 0x081a18, 0x0c2620, 0x133527, 0x1e4a30, 0x35683c)
    static let list = Shades(0, 1, 2)
    static let step = 3.3

    var l: Land
    let homes: [(Double, Double)]

    /// The land before it is cut into steps: your slope, a valley that opens away from you, and a hill on either side.
    static func land(_ x: Double, _ z: Double) -> Double {
        let mid = 34 * sin(z / 135 + 0.5), off = x - mid, a = abs(off)
        var y = 150 * exp(-pow(max(0, z + 10) / 210, 1.35)) * exp(-pow(x / 330, 2))
        y += (off < 0 ? 0.50 : 0.42) * a * a / (a + 95)
        y += 30 * (noise(x / 105 + 2, z / 105, 4) - 0.5) + 11 * (noise(x / 47, z / 47, 5) - 0.5)
        y += 34 * exp(-(pow((x + 28) / 44, 2) + pow((z - 285) / 50, 2)))                    // a knoll with the village on it
        y += smooth(520, 1100, z) * 190 * pow(rough(x / 300 + 1, z / 420, 8), 1.4)
        return y
    }

    static func cut(_ x: Double, _ z: Double) -> (y: Double, edge: Double, level: Double, raw: Double) {
        let r = land(x, z), k = r / step, level = k.rounded(.down)
        let sx = (land(x + 1, z) - r), sz = (land(x, z + 1) - r), slope = max(0.02, hypot(sx, sz))
        let edge = (k - level) * step / slope                                             // metres in from the outer edge
        return (level * step + (edge < 1.0 ? 0.55 : 0), edge, level, slope)
    }

    static func haze(_ d: Double) -> Double { min(1, max(0, (d - 210) / 760)) }
    static func mist(_ x: Double, _ z: Double) -> Double { 0.5 * smooth(0.50, 0.72, rough(x / 190 + 4, z / 110, 91)) * smooth(230, 420, z) }

    init(_ size: CGSize) {
        l = Land(size, Camera(x: 0, z: 40, eye: 210, horizon: 1.06, focal: 1.0))
        homes = [(-38, 268), (-20, 262), (-52, 284), (-8, 278), (-33, 290), (-14, 298), (-46, 304), (74, 372), (90, 380), (-120, 210), (128, 236)]
        sky()
        ground()
        things()
        close()
    }

    private mutating func sky() {
        for y in 0..<l.p.h { for x in 0..<l.p.w {
            let up = (Double(y) - l.hor) / l.H, u = Double(x) / l.H, side = Double(x) / l.W - 0.62
            let bank = rough(u * 1.5 + 0.8 * noise(u * 3, up * 7, 3), up * 10, 5) - 0.5
            let t = 0.02 + 1.9 * pow(max(0, up), 0.82) + 0.34 * side * side - 0.55 * bank * min(0.5, 0.06 + up * 1.6)
            l.p[x, y] = Terraces.sky.at(t, x, y)
        } }
    }

    private mutating func ground() {
        let hw = l.W / 2, f = l.f, eye = l.cam.eye
        l.ground(near: 3, far: 2600, height: { x, z in
            let c = Terraces.cut(x, z)
            return z > 760 ? (Terraces.land(x, z), -1) : (c.y, c.edge)
        }) { p, s in
            let haze = min(1, Terraces.haze(s.depth) + Terraces.mist(s.x, s.z)), k = Int(Terraces.list.at(haze, s.px + 1, s.py + 2))
            if s.tag < 0 { // wooded hills far away
                let lit = 0.40 - 0.9 * s.gx * 0.6 + 0.5 * (rough(s.x / 16, s.z / 22, 51) - 0.5)
                p[s.px, s.py] = Terraces.grass[max(1, k)].at(lit, s.px, s.py); return
            }
            let level = (Terraces.land(s.x, s.z) / Terraces.step).rounded(.down), jump = s.gz > 1.2 || s.gx * s.gx + s.gz * s.gz > 3
            let part = (s.x * 0.55 + s.z * 0.83 + 60 * noise(level * 1.31, 3, 53)) / 38, paddy = part.rounded(.down)
            if s.below >= 1 && jump { // the bank under a terrace
                let tuft = noise(Double(s.px) * 0.9, Double(s.py) * 0.5, 55) - 0.5
                p[s.px, s.py] = Terraces.grass[k].at(0.56 - 0.055 * s.below + 0.35 * tuft + 0.10 * haze, s.px, s.py); return
            }
            if s.tag < 1.0 { p[s.px, s.py] = Terraces.grass[k].at(0.68 + 0.4 * (noise(s.x * 0.8, s.z * 0.8, 57) - 0.5) - 0.20 * haze, s.px, s.py); return } // the low wall around the water
            if part - paddy < 0.028, s.depth < 420 { p[s.px, s.py] = Terraces.grass[k].at(0.62, s.px, s.py); return }
            let crop = noise(level * 2.7, paddy * 3.1, 59)
            if crop > 0.60 - 0.75 * smooth(300, 560, s.depth) || s.depth > 560 {
                let rows = noise(s.x * 1.1, s.z * 0.55, 61) - 0.5
                if crop > 0.84, s.depth < 480 { p[s.px, s.py] = Terraces.ripe.at(0.52 + 0.55 * rows - 0.2 * haze, s.px, s.py) } else { p[s.px, s.py] = Terraces.grass[k].at(0.44 + 0.36 * rows + 0.30 * (noise(level, paddy, 63) - 0.4), s.px, s.py) }
                return
            }
            // Still water shows the sky: high and dark near you, low and light far away.
            let down = (eye - s.y) / s.depth, side = (Double(s.px) - hw) / f - 0.12
            let shade = 0.08 + 0.95 * pow(min(1, max(0, down)), 0.85) - 0.12 * exp(-side * side / 0.05) + 0.13 * (noise(level * 1.9, paddy * 2.1, 65) - 0.5)
            let back = s.tag < 3.4 ? 0.16 * (1 - (s.tag - 1) / 2.4) : 0
            p.cycle(s.px, s.py, shade + back + 0.07 * (rough(s.x / 7, s.z / 7, 67) - 0.5), Terraces.water, turn: (s.depth * 0.35 + 5 * noise(s.x / 12, s.z / 9, 69)) / (2 * .pi))
        }
    }

    private mutating func things() {
        var list: [(d: Double, x: Double, z: Double, kind: Int, seed: Int)] = []
        for i in -60...60 { for j in 4...110 {
            let n = i * 131 + j, x = (Double(i) + noise(Double(n), 1, 71) - 0.5) * 9 * (1 + Double(j) / 90), z = Double(j) * 9 + 9 * noise(Double(n), 2, 72), q = l.spot(x, 0, z)
            guard q.d > 45, q.x > -60, q.x < l.W + 60 else { continue }
            if homes.contains(where: { hypot($0.0 - x, $0.1 - z) < 9 }) { continue }
            let wood = smooth(0.56, 0.66, rough(x / 85 + 7, z / 85, 73)) * smooth(130, 230, z) + smooth(560, 760, z)
            if wood > 0.15 + 0.8 * noise(Double(n) * 0.71, 5, 74) { list.append((q.d, x, z, noise(Double(n), 9, 75) > 0.78 && z < 420 ? 1 : 0, n)) }
        } }
        for (n, h) in homes.enumerated() { list.append((l.spot(h.0, 0, h.1).d, h.0, h.1, 2, n)) }
        for t in list.sorted(by: { $0.d > $1.d }) {
            let y = Terraces.cut(t.x, t.z).y
            switch t.kind { case 0: tree(t.x, y, t.z, t.seed); case 1: palm(t.x, y, t.z, t.seed); default: hut(t.x, y, t.z, t.seed) }
        }
    }

    private mutating func tree(_ x: Double, _ y: Double, _ z: Double, _ seed: Int) {
        let r0 = 4.2 + 2.6 * noise(Double(seed), 3, 76), q = l.spot(x, y + r0 * 0.9, z), r = r0 * l.f / q.d
        guard r > 0.8 else { return }
        let haze = min(1, Terraces.haze(q.d) + Terraces.mist(x, z))
        for j in Int(-r)...Int(r) + 1 { for i in Int(-r * 1.15)...Int(r * 1.15) {
            let u = Double(i) / (r * 1.15), v = Double(j) / r, speck = noise(Double(i) * 0.55 + 40, Double(j) * 0.55 + 40, seed) - 0.5
            if u * u + v * v > 1 + speck * 0.8 { continue }
            let px = Int(q.x) + i, py = Int(q.y) + j, k = Int(Terraces.list.at(haze, px + 1, py + 2))
            l.dot(px, py, q.d - 3, Terraces.grass[k].at(0.34 + 0.27 * v + 0.13 * u + 0.45 * speck, px, py))
        } }
    }

    private mutating func palm(_ x: Double, _ y: Double, _ z: Double, _ seed: Int) {
        let q = l.spot(x, y, z), tall = (11 + 5 * noise(Double(seed), 3, 77)) * l.f / q.d, lean = (noise(Double(seed), 4, 78) - 0.5) * 0.5
        guard tall > 6 else { return }
        let k = Int(Terraces.list.at(Terraces.haze(q.d), 1, 1)); var px = q.x, py = q.y
        for i in 0...Int(tall) { let t = Double(i) / tall; px = q.x + lean * tall * t * t; py = q.y + Double(i); l.dot(Int(px), Int(py), q.d - 2, Terraces.grass[k].at(0.05 + 0.2 * t, Int(px), Int(py))) }
        for n in 0..<9 {
            let a = (Double(n) + 0.5 * noise(Double(n), Double(seed), 79)) / 9 * 1.6 * .pi - 0.3 * .pi, reach = tall * 0.42
            for i in 0...max(2, Int(reach * 1.4)) {
                let t = Double(i) / max(2, reach * 1.4), fx = px + cos(a) * reach * t, fy = py + reach * (0.8 * sin(a) * t - 0.6 * t * t) + 1
                for d in 0...Int(max(0, tall * 0.07 * sin(t * .pi))) { l.dot(Int(fx), Int(fy) - d, q.d - 3, Terraces.grass[k].at(0.36 + 0.3 * cos(a) * t + 0.25 * sin(a) - 0.1 * Double(d), Int(fx), Int(fy) - d)) }
            }
        }
    }

    /// A house on posts under a steep thatched roof, with its lamp on.
    private mutating func hut(_ x: Double, _ y: Double, _ z: Double, _ n: Int) {
        let s = 1.35, base = rect(x, z, 5.4 * s, 5 * s, turn: 0.3 * Double(n % 3) - 0.3), eave = rect(x, z, 8.6 * s, 8 * s, turn: 0.3 * Double(n % 3) - 0.3), tip = (x, y + 10.5 * s, z)
        l.block(base, y - 2, y + 4.4 * s, top: { _, _, a, b in Terraces.roof.at(0, a, b) }) { _, u, v, a, b in v > 0.42 && v < 0.9 && abs(u - 0.5) < 0.24 ? Terraces.lamp.at(0.3 + 0.7 * v, a, b) : Terraces.roof.at(0.18 + 0.2 * u, a, b) }
        for i in [2, 1, 3, 0] {
            let a = eave[i], b = eave[(i + 1) % 4]
            l.face([(a.0, y + 3.3 * s, a.1), (b.0, y + 3.3 * s, b.1), tip]) { u, v, px, py in Terraces.roof.at([0.62, 0.80, 0.4, 0.34][i] + 0.12 * v + 0.35 * (noise(Double(px) * 0.9, Double(py) * 0.35, 81) - 0.5), px, py) }
        }
    }

    /// Where you stand: the grassy edge of the top terrace, and big leaves in the corners.
    private mutating func close() {
        let W = l.W, H = l.H, unit = l.unit
        for x in 0..<l.p.w {
            let u = Double(x) / W, bend = pow(abs(u - 0.5) * 1.9, 2.3)
            let edge = H * (0.035 + 0.12 * bend) + 8 * unit * rough(Double(x) / (22 * unit), 1, 101) + 13 * unit * pow(noise(Double(x) * 0.6 / unit, 2, 103), 2.6)
            for y in 0..<max(0, min(l.p.h, Int(edge))) {
                let down = (edge - Double(y)) / (28 * unit)
                l.p[x, y] = Terraces.dark.at(0.80 - 1.1 * down + 0.6 * (noise(Double(x) * 0.7, Double(y) * 0.22, 105) - 0.5), x, y)
            }
        }
        let c = H / 130, rad = Double.pi / 180
        let left = [(-3.0, 30.0, 40.0, 34.0), (-4, 16, 16, 44), (-4, 2, 48, 36), (-4, 0, 20, 34)]
        let right = [(3.0, 10.0, 130.0, 26.0), (4, 0, 160, 30)]
        for (x, y, a, long) in left { blade(x * c, y * c, a * rad, long * c) }
        for (x, y, a, long) in right { blade(W + x * c, y * c, a * rad, long * c) }
    }

    /// One long banana leaf, torn along its veins.
    private mutating func blade(_ x: Double, _ y: Double, _ angle: Double, _ long: Double) {
        let half = long * 0.15, reach = Int(long) + 3, unit = l.unit
        for c in max(0, Int(x) - reach)...max(0, min(l.p.w - 1, Int(x) + reach)) { for r in max(0, Int(y) - reach)...max(0, min(l.p.h - 1, Int(y) + reach)) {
            let dx = Double(c) - x, dy = Double(r) - y, way = cos(angle) > 0 ? 1.0 : -1.0
            let t = (dx * cos(angle) + dy * sin(angle)) / long, s = dy * cos(angle) - dx * sin(angle) + long * 0.16 * t * t * way
            guard t > 0, t < 1 else { continue }
            let vein = (t * long - abs(s) * 0.5) / (6 * unit), torn = noise(vein.rounded(.down), way, 107 + Int(long))
            let edge = half * sin(.pi * pow(t, 0.62)) * (torn > 0.72 ? 0.62 : 1), off = abs(s)
            if off > edge { continue }
            let upper = s * way > 0
            var light = (upper ? 0.60 : 0.28) + 0.14 * t - 0.2 * off / max(1, half) + (vein - vein.rounded(.down) < 0.2 ? -0.16 : 0)
            if off < 0.9 * unit { light = 1 } else if off > edge - 1.1 { light = upper ? 0.9 : 0.5 }
            l.p[c, r] = Terraces.dark.at(light, c, r)
        } }
    }
}
