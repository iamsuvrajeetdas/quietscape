import AppKit

let desert = Theme(
    id: "desert-dunes", name: "Desert Vivid", icon: "moon.stars",
    mood: "Wind over the great dunes at eight in the evening",
    ground: rgb(16, 19, 29),
    rim: [0xe0955a, 0xe8bd6a, 0xe0955a, 0xd0567a, 0x7a6ad8, 0xd0567a],
    animation: { Cycle(Dunes($0).l.p) },
    bar: stubbornCamel)

/// The great sand sea of Arabia an hour after sunset, seen from the crest of a high dune. Only the blown sand moves.
private struct Dunes {
    static let sky = Shades(0xb08d74, 0x94817a, 0x73757f, 0x566579, 0x40526b, 0x2f405a, 0x22314a, 0x18253a, 0x111b2d, 0x0c1422)
    static let sand = Shades(0x10131d, 0x181926, 0x242231, 0x352d38, 0x4a3c40, 0x644f49, 0x806552, 0x9c7e60, 0xb79870, 0xcdb084)
    static let far = Shades(0x2b3447, 0x3b4152, 0x4f4f5b, 0x675f62, 0x80726a)
    static let blown = Shades(0x2a2836, 0x3b343f, 0x51454a, 0x6b5a55, 0x877160, 0xa38a6e, 0xbfa37f, 0xd6bc94)
    static let cloth = Shades(0x17131a, 0x2b2025, 0x47302c, 0x6b4636)
    static let lamp = Shades(0xc96a2c, 0xf5a24a, 0xffdc97)
    static let star = Shades(0x5d708a, 0x9fb0c0, 0xe4e6de)
    static let half = Shades(0, 1)
    static let light = (x: -0.78, y: 0.36, z: 0.36)
    static let camel = ["ff...........", "fff....ff....", ".ff...ffff...", ".ff..ffffff..", ".fffffffffff.", "..ffffffffff.", "...fffffffff.", "...ffff.ffff."]

    var l: Land
    let camp = (x: -346.0, z: 712.0)
    private var part: [Float] // the place on its dune of every pixel, to find the crests

    /// Long slope up on the windy side, a sharp crest, and a steep face behind it. The second value is the place on that way, from 0 to 1.
    static func dunes(_ x: Double, _ z: Double) -> (Double, Double) {
        func row(_ size: Double, _ tall: Double, _ seed: Int) -> (Double, Double) {
            let bend = size * 0.95 * noise(x / size / 2.3, z / size / 1.25, seed) + size * 0.10 * noise(x / size * 1.7, z / size * 1.9, seed + 1)
            let p = (x * 0.93 - z * 0.36 + bend) / size, n = p.rounded(.down), t = p - n
            let up = t < 0.72 ? pow(t / 0.72, 1.5) : pow(1 - (t - 0.72) / 0.28, 1.15)
            return (up * tall * (0.30 + 0.95 * noise(x / size / 1.4 + n * 7.3, z / size / 1.5, seed + 2)), t)
        }
        let a = row(250, 92, 3), b = row(74, 11, 9)
        return (a.0 + b.0 * (a.1 < 0.72 ? smooth(0, 0.18, a.1) * (1 - smooth(0.52, 0.70, a.1)) : 0), a.1)
    }

    static func height(_ x: Double, _ z: Double) -> (Double, Double) {
        let (d, t) = dunes(x, z)
        return (d * (0.35 + 0.65 * smooth(60, 260, z)) * (1 - 0.72 * smooth(1300, 3000, z)) + smooth(2400, 5200, z) * 150 * noise(x / 1500, z / 1800, 17), t)
    }

    init(_ size: CGSize) {
        l = Land(size, Camera(x: -400, z: 300, eye: 245, yaw: 0.30, horizon: 0.84, focal: 1.05)); part = [Float](repeating: 0, count: l.p.w * l.p.h)
        sky(); ground(); tents(); close(); wind()
    }

    private mutating func sky() {
        for y in 0..<l.p.h { for x in 0..<l.p.w {
            let up = (Double(y) - l.hor) / l.H, u = Double(x) / l.H, side = Double(x) / l.W - 0.24
            let bank = rough(u * 1.0 + 0.6 * noise(u * 3, up * 7, 3), up * 14, 5) - 0.5
            let t = 0.03 + 2.3 * pow(max(0, up), 0.72) + 0.42 * side * side - 0.25 * bank * min(0.4, 0.05 + up * 1.4)
            l.p[x, y] = Dunes.sky.at(t, x, y)
            let n = noise(Double(x), Double(y), 7)
            if up > 0.05, n > 0.9965 - 0.0035 * min(1, up * 3) { l.p[x, y] = Dunes.star.at(noise(Double(x), Double(y), 8), x, y) }
        } }
        let r = 9.0 * l.unit, cx = 0.80 * l.W, cy = 0.90 * l.H // a young moon
        for j in Int(-r)...Int(r) { for i in Int(-r)...Int(r) where hypot(Double(i), Double(j)) <= r && hypot(Double(i) - r * 0.42, Double(j) - r * 0.30) > r * 0.98 { l.p[Int(cx) + i, Int(cy) + j] = Dunes.star.at(1, i, j) } }
    }

    private mutating func ground() {
        let L = Dunes.light, camp = camp, w = l.p.w
        var part = part
        l.ground(near: 3, far: 7000, height: Dunes.height) { p, s in
            part[s.py * w + s.px] = Float(s.tag)
            let n = 1 / sqrt(1 + s.gx * s.gx + s.gz * s.gz), lit = max(0, (L.y - s.gx * L.x - s.gz * L.z) * n), melt = smooth(800, 3300, s.depth)
            let fill = 0.5 + 0.5 * (0.62 + s.gx * 0.55 - s.gz * 0.35) * n // the blue of the sky lights what the west does not
            let ripple = s.depth < 520 ? (1 - s.depth / 520) * sin((s.x * 0.9 - s.z * 0.3 + 5 * noise(s.x / 14, s.z / 14, 45)) * 1.3) : 0
            var t = 0.08 + 0.20 * fill + 0.60 * lit * (1 - 0.6 * melt) + 0.06 * (rough(s.x / 45, s.z / 45, 43) - 0.5) + 0.03 * ripple
            if s.tag > 0.60, s.tag < 0.72 { t += 0.13 * (s.tag - 0.60) / 0.12 * (1 - melt) } // the crest catches the most
            if s.tag < 0.12 { t -= 0.10 * (1 - s.tag / 0.12) * (1 - melt) }
            t += 0.55 * pow(max(0, 1 - hypot(s.x - camp.x, (s.z - camp.z + 9) * 1.1) / 52), 1.7) // firelight
            if Dunes.half.at(melt * 1.5 - 0.1, s.px + 1, s.py + 2) == 1 { p[s.px, s.py] = Dunes.far.at(0.02 + 0.75 * t * (1 - 0.5 * melt) + 0.46 * melt, s.px, s.py) }
            else { p[s.px, s.py] = Dunes.sand.at(t, s.px, s.py) }
        }
        self.part = part
    }

    /// A small camp: two black tents, a fire, and camels lying in wait.
    private mutating func tents() {
        let before = l.depth
        defer { for i in before.indices where l.depth[i] != before[i] { l.depth[i] = 40 } } // no sand blows off a tent
        for (dx, dz, w) in [(-20.0, 12.0, 27.0), (17, 16, 21)] {
            let x = camp.x + dx, z = camp.z + dz, q = l.spot(x, Dunes.height(x, z).0, z), u = l.f / q.d, half = w / 2 * u, tall = 9.5 * u
            for j in 0..<max(3, Int(tall)) { for i in Int(-half * 1.25)...Int(half * 1.25) {
                let v = Double(j) / tall, a = Double(i) / half, roof = 1 - 0.62 * pow(abs(a), 1.1) - 0.20 * abs(sin(a * 4.7))
                if v > roof || (abs(a) > 1 && v > 0.42 * (1.25 - abs(a)) / 0.25) { continue }
                let door = v < 0.42 - 0.3 * abs(a) && abs(a) < 0.55, x = Int(q.x) + i, y = Int(q.y) + j
                l.dot(x, y, q.d - 45, door ? Dunes.lamp.at(0.75 - 0.8 * abs(a) - 0.2 * v, x, y) : Dunes.cloth.at(0.45 + 0.4 * v - 0.25 * a, x, y))
            } }
        }
        let q = l.spot(camp.x - 2, Dunes.height(camp.x - 2, camp.z - 8).0, camp.z - 8), r = max(1, Int(2.0 * l.f / q.d))
        for j in 0..<r * 2 { for i in -r...r where abs(i) <= r - j / 2 { l.dot(Int(q.x) + i, Int(q.y) + j, q.d - 30, Dunes.lamp.at(1 - 0.5 * Double(j) / Double(r * 2), i, j)) } }
        for (dx, dz) in [(-34.0, -30.0), (-14, -40), (12, -36)] {
            let x = camp.x + dx, z = camp.z + dz, q = l.spot(x, Dunes.height(x, z).0, z), s = 1.0 * l.f / q.d, rows = Dunes.camel
            for j in 0..<Int(Double(rows.count) * s) { for i in 0..<Int(Double(rows[0].count) * s) {
                guard Array(rows[rows.count - 1 - Int(Double(j) / s)])[Int(Double(i) / s)] == "f" else { continue }
                l.dot(Int(q.x) + i, Int(q.y) + j, q.d - 30, Dunes.cloth.at(1.0 - 0.05 * Double(i) / s, Int(q.x) + i, j))
            } }
        }
    }

    /// The crest you stand on, dark, with a clean edge.
    private mutating func close() {
        for x in 0..<l.p.w {
            let u = Double(x) / l.W, edge = l.H * (0.05 + 0.20 * pow(max(0, u - 0.42) / 0.58, 1.9) + 0.03 * pow(max(0, 0.3 - u) / 0.3, 2)) + 1.5 * l.unit * noise(Double(x) / (40 * l.unit), 1, 81)
            for y in 0..<max(0, min(l.p.h, Int(edge))) {
                let down = (edge - Double(y)) / (46 * l.unit)
                l.p[x, y] = Dunes.sand.at((Double(y) > edge - 2.2 * l.unit ? 0.42 : 0.27) - 0.27 * min(1, down) + 0.05 * sin(Double(y) / (2.4 * l.unit) + Double(x) / (22 * l.unit) + 4 * noise(Double(x) / (50 * l.unit), Double(y) / (20 * l.unit), 83)), x, y)
                l.depth[y * l.p.w + x] = 40
            }
        }
    }

    /// Sand that streams up the slopes and off the crests, always to the right. Each wisp comes back after one cycle, so it seems to go on forever.
    private mutating func wind() {
        let w = l.p.w, h = l.p.h
        guard h > 2 else { return }
        var thick = [Float](repeating: 0, count: w * h), deep = [Float](repeating: 1e9, count: w * h), dust = thick
        // Smoke-like plumes behind every crest: a place where something much farther away starts above.
        for y in 1..<h - 1 { for x in 0..<w {
            let a = l.depth[y * w + x], b = l.depth[(y + 1) * w + x]
            let side = x + 1 < w && part[y * w + x] < 0.72 && part[y * w + x] > 0.5 && part[y * w + x + 1] >= 0.72
            guard a > 41, a < 1250, side || b > a * 1.10 + 12 else { continue }
            let d = max(150, Double(a)), long = min(110, 42000 / d) * l.unit, gust = (1 - 0.8 * smooth(600, 1200, Double(a))) * smooth(0.30, 0.66, noise(Double(x) / (60 * l.unit), Double(y) / (34 * l.unit), 91))
            if gust < 0.05 { continue }
            for i in 0..<Int(long) {
                let t = Double(i) / long, px = x + i, rise = t * long * 0.20 + 1, puff = 1 + 8 * t * l.unit * min(1, 420 / d)
                if px >= w { break }
                for j in 0...Int(puff * 2) {
                    let py = y + Int(rise - puff * 0.7) + j; if py < 0 || py >= h { continue }
                    let k = py * w + px, v = Float(gust * pow(1 - t, 1.4) * (1 - abs(Double(j) / puff - 1) * 0.8))
                    if l.depth[k] < a * 0.72 { continue }
                    if v > thick[k] { thick[k] = v; deep[k] = a; dust[k] = v }
                }
            }
        } }
        // Low streaks that crawl over the near slopes.
        for y in 0..<h { for x in 0..<w {
            let k = y * w + x, d = Double(l.depth[k]); guard d > 60, d < 1500 else { continue }
            let u = l.unit, s = noise(Double(x) / (70 * u), (Double(y) - Double(x) * 0.10) / (4.5 * u * max(0.45, min(1.4, 420 / d))), 93)
            let v = Float(0.62 * smooth(0.66, 0.92, s) * (1 - smooth(900, 1500, d)))
            if v > thick[k] { thick[k] = v; deep[k] = Float(d) }
        } }
        for y in 0..<h { for x in 0..<w { // dust that hangs in the plume, lit from the west
            let v = Double(dust[y * w + x]); guard v > 0.06, Dunes.half.at(v * 1.5, x + 1, y) == 1 else { continue }
            func sum(_ c: UInt32) -> Int { Int(c & 255) + Int(c >> 8 & 255) + Int(c >> 16 & 255) }
            let c = Dunes.blown.at(0.18 + 0.50 * v, x, y); if sum(c) > sum(l.p[x, y]) { l.p[x, y] = c }
        } }
        for y in 0..<h { for x in 0..<w {
            let k = y * w + x; guard thick[k] > 0.10 else { continue }
            let L = (deep[k] < 500 ? 44.0 : deep[k] < 1100 ? 30 : 20) * l.unit, a = Double(x) / L, row = Double(y) / (2.2 * l.unit) - Double(x) * 0.07
            for step in 0..<Cycle.steps {
                let m = (a - Double(step) / Double(Cycle.steps)), f = (m - m.rounded(.down)) // place in the wisp, always the same after one cycle
                let one = noise(f * 5, row, 95), two = noise((f - 1) * 5, row, 95), wisp = one * (1 - smooth(0.7, 1, f)) + two * smooth(0.7, 1, f)
                if wisp * Double(thick[k]) * 1.5 > 0.34 + 0.34 * noise(Double(x), Double(y), 96) { l.p.fall(x, y, step: step, Dunes.blown) }
            }
        } }
    }
}
