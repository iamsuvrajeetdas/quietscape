import AppKit

let jodhpur = Theme(
    id: "rajasthan-noon", name: "Jodhpur Vivid", icon: "building.2",
    mood: "Lamps come on in the blue city below the fort",
    ground: rgb(16, 26, 42),
    rim: [0x3f7fe0, 0x8a7be8, 0xe07a9a, 0xf0a95a, 0xe07a9a, 0x8a7be8],
    animation: { Cycle(BlueCity($0).l.p, BlueCity.water) },
    bar: kiteOnTheRoof)

/// The blue city of Jodhpur after sunset, from the wall of its fort. Only the lake moves.
private struct BlueCity {
    static let sky = Shades(0xe9c592, 0xd2b793, 0xaeaa9d, 0x86979d, 0x647f91, 0x4a6881, 0x37536d, 0x294159, 0x1e3247, 0x162636, 0x101b28)
    static let farSand = Shades(0x4b5566, 0x636769, 0x7f7a71, 0x9b8e7b, 0xb3a285)
    static let stone = Shades(0x2b2529, 0x46362f, 0x664b37, 0x886541, 0xaa8250, 0xc99f64, 0xe2bd80)
    static let blue = Shades(0x13233a, 0x1c3554, 0x294b72, 0x3a6690, 0x5486ad, 0x7aa6c4, 0xa5c5d6)
    static let farBlue = Shades(0x2b4058, 0x3b556f, 0x506c85, 0x6b8599, 0x8a9fab)
    static let white = Shades(0x333c4a, 0x55606c, 0x7e8789, 0xa9aca3, 0xcfcbb8)
    static let lamp = Shades(0xd9772c, 0xffb24e, 0xffe19a)
    static let water = Shades(0xd0b48e, 0x9ba19c, 0x70899a, 0x4f6f87, 0x385771, 0x28425a, 0x1c3046)
    static let dark = Shades(0x0b0c12, 0x14141b, 0x201c22, 0x30282a, 0x463833, 0x66503f)
    static let half = Shades(0, 1)
    static let light = (x: -0.80, y: 0.33, z: 0.42)

    var l: Land

    func height(_ x: Double, _ z: Double) -> (Double, Double) {
        let hill = 60 * exp(-pow(max(0, z + 5) / 62, 1.8)) + 5 * noise(x / 120, z / 120, 5), far = smooth(900, 1500, z)
        let mound = 78 * exp(-(pow((x - 330) / 330, 2) + pow((z - 1750) / 260, 2)))
        return (hill + far * 95 * pow(rough(x / 420 + 2, z / 520, 15), 1.7) + mound, far)
    }

    init(_ size: CGSize) {
        l = Land(size, Camera(x: 0, z: 0, eye: 112, horizon: 0.80, focal: 1.0))
        sky()
        ground()
        city()
        close()
    }

    static func haze(_ d: Double) -> Double { min(1, max(0, (d - 420) / 1500)) }

    private mutating func sky() {
        for y in 0..<l.p.h { for x in 0..<l.p.w {
            let up = (Double(y) - l.hor) / l.H, u = Double(x) / l.H, side = Double(x) / l.W - 0.22
            let bank = rough(u * 1.1 + 0.6 * noise(u * 3, up * 7, 3), up * 13, 5) - 0.5
            let t = 0.02 + 1.85 * pow(max(0, up), 0.80) + 0.22 * side * side - 0.40 * bank * min(0.45, 0.05 + up * 1.4)
            l.p[x, y] = BlueCity.sky.at(t, x, y)
            if up > 0.17, noise(Double(x) * 1.7, Double(y) * 1.9, 7) > 0.972 { l.p[x, y] = BlueCity.sky.at(t - 0.32, x, y) } // the first stars
        } }
    }

    private mutating func ground() {
        let L = BlueCity.light, me = self
        l.ground(near: 3, far: 5600, height: { me.height($0, $1) }) { p, s in
            let n = 1 / sqrt(1 + s.gx * s.gx + s.gz * s.gz), lit = (L.y - s.gx * L.x - s.gz * L.z) * n
            let lake = pow((s.x + 118) / 92, 2) + pow((s.z - 345) / 52, 2) + 0.5 * (noise(s.x / 22, s.z / 22, 31) - 0.5)
            if lake < 1 {
                if lake > 0.90 { p[s.px, s.py] = BlueCity.stone.at(0.5, s.px, s.py); return }
                p.cycle(s.px, s.py, 0.30 + 0.45 * (1 - s.z / 420) + 0.24 * (noise(s.x / 16, s.z / 5, 33) - 0.5) + 0.3 * smooth(0.6, 0.95, lake), BlueCity.water, turn: s.depth * 0.11 + 1.3 * noise(s.x / 14, s.z / 10, 35)); return
            }
            if s.tag > 0.02 { p[s.px, s.py] = BlueCity.farBlue.at(0.36 + 0.6 * lit + 0.3 * (rough(s.x / 60, s.z / 90, 37) - 0.5), s.px, s.py); return }
            let lane = noise(s.x / 9, s.z / 9, 39)
            p[s.px, s.py] = lane > 0.80 ? BlueCity.lamp.at(0.1, s.px, s.py) : BlueCity.dark.at(0.35 + 0.6 * lane, s.px, s.py)
        }
    }

    // MARK: buildings

    private mutating func house(_ x: Double, _ z: Double, _ w: Double, _ d: Double, _ y: Double, _ tall: Double, _ turn: Double, _ s: Shades, _ n: Int, windows: Double = 0.5, top: Double = 0) {
        let far = BlueCity.haze(l.spot(x, y, z).d)
        l.block(rect(x, z, w, d, turn: turn), y - 4, y + tall, top: { u, v, a, b in s.at(0.37 + top + 0.10 * noise(Double(n), 5, 51) + (u < 0.07 || u > 0.93 || v < 0.1 || v > 0.9 ? 0.16 : 0) - 0.1 * far, a, b) }) { a, u, v, px, py in
            let c = (u * w / 3.4), r = (v * (tall + 4) / 3.6), cu = c - c.rounded(.down), rv = r - r.rounded(.down)
            if cu > 0.34, cu < 0.70, rv > 0.35, rv < 0.80, v > 0.3 {
                return noise(Double(n) + c.rounded(.down) * 1.7, r.rounded(.down) * 2.3, 52) > 1 - windows * 0.72 ? BlueCity.lamp.at(0.6, px, py) : s.at(0.08, px, py)
            }
            return s.at(0.36 + 0.30 * cos(a - 2.7) + (v > 0.93 ? 0.16 : 0) + 0.12 * far, px, py)
        }
    }

    /// A dome on thin pillars, the mark of every Rajasthani roof.
    private mutating func chhatri(_ x: Double, _ y: Double, _ z: Double, _ size: Double) {
        let q = l.spot(x, y, z), r = max(1.4, size * l.f / q.d), foot = Int(q.y), leg = max(1, Int(r * 1.0))
        for j in 0..<leg { for i in stride(from: -Int(r * 0.85), through: Int(r * 0.85), by: max(2, Int(r * 0.6))) { l.dot(Int(q.x) + i, foot + j, q.d - size * 3, BlueCity.stone.at(0.70, Int(q.x) + i, foot + j)) } }
        for j in 0...Int(r * 1.05) {
            let half = j == 0 ? r * 1.25 : r * sqrt(max(0, 1 - pow(Double(j) / (r * 1.05), 2)))
            for i in Int(-half)...Int(half) { l.dot(Int(q.x) + i, foot + leg + j, q.d - size * 3, BlueCity.stone.at(0.62 - 0.34 * Double(i) / r + 0.10 * Double(j) / r, Int(q.x) + i, foot + leg + j)) }
        }
        for j in 0..<max(1, Int(r * 0.4)) { l.dot(Int(q.x), foot + leg + Int(r * 1.05) + j, q.d - size * 3, BlueCity.stone.at(0.9, 0, j)) }
    }

    /// The blue city below the fort of Jodhpur, with its lake, its clock tower and the palace on the far hill.
    private mutating func city() {
        for i in -52...52 { for j in 0...78 {
            let n = i * 97 + j, cell = 14.5, z0 = 92 + Double(j) * cell * (1 + Double(j) / 160), x0 = Double(i) * cell * (1 + Double(j) / 160), bend = 0.5 * (noise(x0 / 170, z0 / 170, 71) - 0.5)
            let x = x0 * cos(bend) + 5 * noise(Double(n), 1, 72), z = z0 + x0 * sin(bend) * 0.5 + 5 * noise(Double(n), 2, 72), q = l.spot(x, 0, z)
            guard q.d > 70, q.x > -30, q.x < l.W + 30, z < 1180 else { continue }
            let lake = pow((x + 118) / 104, 2) + pow((z - 345) / 64, 2)
            if lake < 1 || hypot(x - 74, z - 330) < 26 || noise(Double(n) * 1.3, 3, 73) < 0.05 { continue }
            let c = noise(Double(n) * 0.77, 4, 74) + 0.35 * (rough(x / 130, z / 130, 75) - 0.5), far = z > 620 && BlueCity.half.at(smooth(560, 900, z), i & 3, j & 3) == 1
            let s = c > 0.86 ? BlueCity.stone : c > 0.70 ? BlueCity.white : far ? BlueCity.farBlue : BlueCity.blue
            house(x, z, 9.5 + 4 * noise(Double(n), 5, 76), 9 + 4 * noise(Double(n), 6, 76), height(x, z).0, 5 + 9 * pow(noise(Double(n), 7, 76), 1.5), bend + 0.25 * (noise(Double(n), 8, 76) - 0.5), s, n, windows: 0.42)
        } }
        // The clock tower on its square.
        let y = height(74, 330).0
        for (w, a, b) in [(11.0, 0.0, 22.0), (8.5, 22, 33), (6, 33, 39)] { house(74, 330, w, w, y + a, b - a, 0, BlueCity.stone, 900 + Int(a), windows: 0.9, top: 0.2) }
        chhatri(74, y + 39, 330, 3.4)
        let q = l.spot(74, y + 27.5, 325), r = 2.9 * l.f / q.d
        for j in Int(-r)...Int(r) { for i in Int(-r)...Int(r) where Double(i * i + j * j) <= r * r + 1 { l.dot(Int(q.x) + i, Int(q.y) + j, q.d - 8, BlueCity.lamp.at(i == 0 && j >= 0 || j == 0 && i > 0 ? 0 : 1, 0, 0)) } }
        // The palace on the hill far away.
        let p = height(330, 1750).0
        for (dx, w, h) in [(0.0, 150.0, 26.0), (0, 74, 44), (-62, 22, 40), (62, 22, 40)] {
            l.block(rect(330 + dx, 1750, w, 40), p - 14, p + h, top: { _, _, a, b in BlueCity.farSand.at(0.7, a, b) }) { _, u, v, a, b in v > 0.5 && (u * w / 9).truncatingRemainder(dividingBy: 1) > 0.55 && v < 0.85 ? BlueCity.lamp.at(0.4, a, b) : BlueCity.farSand.at(0.62 - 0.3 * u, a, b) }
        }
        let t = l.spot(330, p + 44, 1740), k = 27 * l.f / t.d
        for j in 0...Int(k * 1.25) { let half = k * sqrt(max(0, 1 - pow(Double(j) / (k * 1.25), 2))); for i in Int(-half)...Int(half) { l.dot(Int(t.x) + i, Int(t.y) + j, t.d - 60, BlueCity.farSand.at(0.75 - 0.4 * Double(i) / k, Int(t.x) + i, Int(t.y) + j)) } }
    }

    // MARK: where you stand

    private mutating func close() {
        let W = l.W, H = l.H, unit = l.unit
        let wall = H * 0.085, tooth = 58 * unit
        for x in 0..<l.p.w {
            let k = (Double(x) + 8 * unit) / tooth, part = k - k.rounded(.down), up = part < 0.60 ? 30 * unit * min(1, 0.55 + 1.6 * min(part, 0.60 - part)) : 0
            for y in 0..<Int(wall + up) {
                let brick = Double(y) / (10 * unit), odd = Int(brick) & 1 == 0 ? 0.0 : 0.5, joint = brick - brick.rounded(.down) < 0.12 || ((Double(x) / (24 * unit)) + odd).truncatingRemainder(dividingBy: 1) < 0.05
                let rim = Double(y) > wall + up - 2.5 * unit
                l.p[x, y] = BlueCity.dark.at(rim ? 0.95 : (joint ? 0.12 : 0.40) + 0.25 * (noise(Double(x) / (11 * unit), Double(y) / (8 * unit), 91) - 0.5) + 0.2 * Double(y) / (wall + up) - (part > 0.52 && part < 0.60 ? 0.15 : 0), x, y)
            }
        }
        let gx = 0.80 * W, gy = H * 0.105, a = 0.16 // the cannon points out over the city
        for i in 0..<Int(118 * unit) { let t = Double(i) / (118 * unit), half = unit * (12.5 - 5 * t + (t > 0.94 ? 2.6 : 0) + (abs(t - 0.32) < 0.02 || abs(t - 0.62) < 0.02 ? 1.6 : 0)); for j in Int(-half)...Int(half) { let x = gx - cos(a) * Double(i) + 78 * unit, y = gy + 26 * unit + sin(a) * Double(i) + Double(j); l.p[Int(x), Int(y)] = BlueCity.dark.at(0.26 + 0.55 * Double(j) / half + (abs(t - 0.32) < 0.02 || abs(t - 0.62) < 0.02 || t > 0.94 ? 0.2 : 0), Int(x), Int(y)) } }
        for (cx, r) in [(gx + 34 * unit, 21 * unit)] { for j in Int(-r)...Int(r) { for i in Int(-r)...Int(r) { let d = hypot(Double(i), Double(j)) / r, an = atan2(Double(j), Double(i)); if d < 1, d > 0.80 || d < 0.2 || abs(sin(an * 4)) < 0.16 / d { l.p[Int(cx) + i, Int(gy + 14 * unit) + j] = BlueCity.dark.at(d > 0.80 ? 0.72 - 0.3 * Double(i) / r : 0.55, Int(cx) + i, j) } } } }
    }
}
