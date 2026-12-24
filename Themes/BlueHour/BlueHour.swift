import AppKit

/// A cabin in the snow, with a letter waiting in the red mailbox.
let blueHour = Theme(
    id: "blue-hour", name: "Blue Hour", icon: "snowflake",
    mood: "Snow falls on a cabin, and there is mail",
    ground: rgb(12, 24, 40),
    ink: rgb(150, 190, 215),
    animation: { Cycle(Valley($0.size).base) },
    mascot: nil,
    bar: sneezingSnowman,
    vivid: true)

/// A snowy valley just after sundown, seen from under a spruce. Only the falling snow moves.
private struct Valley {
    static let sky = Shades(0xd3e4e8, 0xb4d0dc, 0x94bacd, 0x76a3bd, 0x5b8bab, 0x467497, 0x355f82, 0x294c6d, 0x203d5a, 0x18304a, 0x12263c)
    static let peak = Shades(0x3f6b90, 0x527fa2, 0x6d98b6, 0x8db1c7, 0xafcad8)
    static let snow = Shades(0x2d4f74, 0x3f678d, 0x5782a5, 0x749dba, 0x95b8cd, 0xb7d1dd, 0xd6e6ea, 0xf0f6f3)
    /// Needles from near to far, and the snow lying on them.
    static let needles = [Shades(0x0c2230, 0x12303c, 0x1a3f49, 0x275359), Shades(0x1c3c50, 0x264c5e, 0x33606f), Shades(0x3b6680, 0x4a7990, 0x5e8da2)]
    static let load = [Shades(0x4b7698, 0x7ba3bf, 0xb3cfdc, 0xe4eff0), Shades(0x557f9f, 0x7fa6c0, 0xafcbd8), Shades(0x6d99b4, 0x8cb2c7, 0xaac8d6)]
    static let wood = Shades(0x1d1a22, 0x33262a, 0x533a33, 0x7a5540)
    static let lamp = Shades(0xe08a3c, 0xffb956, 0xffe09a)
    static let glow = Shades(0x9aa6ac, 0xc9b99c, 0xf0d49c)
    static let half = Shades(0, 1) // not colors: mixes the glow into the snow
    static let red = Shades(0x7c2430, 0xc23b3e)
    static let dark = Shades(0x07121f, 0x0b1b2b, 0x102639, 0x17344a, 0x244a63)
    static let flake = Shades(0x3a5a78, 0x567892, 0x7497ae, 0x93b3c6, 0xb2ccd9, 0xd0e2e8, 0xeaf3f3, 0xffffff)

    private(set) var base: Pixels
    private var w: Int { base.w }
    private var h: Int { base.h }
    private let W: Double, H: Double, horizon: Double, unit: Double // `unit` is one pixel on a MacBook
    private var frame: [Bool] = []

    init(_ size: CGSize) {
        base = Pixels(size)
        W = Double(base.w)
        H = Double(base.h)
        unit = H / 369
        horizon = 0.44 * H
        drawSky()
        drawField()
        drawForest()
        cabin(W * 0.655, 0.245 * H)
        drawFrame()
        drawSnow()
    }

    private mutating func drawSky() {
        for y in 0..<h { for x in 0..<w {
            let up = (Double(y) - horizon) / (H - horizon), u = Double(x) / H
            let bank = rough(u * 1.5 + 0.7 * noise(u * 3, up * 4, 3), up * 4.2, 5) - 0.5 // soft snow clouds
            base[x, y] = Valley.sky.at(0.03 + 0.93 * pow(max(0, up), 0.72) - 0.55 * bank * (0.35 + up), x, y)
        } }
        // Two ranges of mountains, lit by the last light on the left.
        for (summits, dim, seed) in [([(0.05, 0.25), (0.24, 0.40), (0.44, 0.24), (0.78, 0.33), (0.97, 0.43)], 0.26, 11), ([(-0.02, 0.24), (0.14, 0.16), (0.37, 0.19), (0.62, 0.15), (0.88, 0.22)], 0.0, 17)] {
            func top(_ x: Double) -> Double {
                let jag = 0.030 * (rough(x / (26 * unit), 1, seed) - 0.5)
                return horizon + H * (jag + summits.map { $0.1 - abs(x - $0.0 * W) / max(H, W / 1.55) * (0.52 + 0.5 * noise(x / (60 * unit), $0.0 * 9, seed + 1)) }.max()!)
            }
            for x in 0..<w {
                let t = top(Double(x)), slope = (top(Double(x) + 6 * unit) - top(Double(x) - 6 * unit)) / (12 * unit)
                for y in Int(horizon * 0.9)..<max(Int(horizon * 0.9), min(h, Int(t))) {
                    let down = (t - Double(y)) / (H * 0.3), rib = rough(Double(x) / (11 * unit) + down * 3, down * 3.5, seed + 3) - 0.5
                    base[x, y] = Valley.peak.at(0.46 + 0.36 * max(-1, min(1, slope * 1.3 + rib * 3)) + dim - 0.10 * down, x, y)
                }
            }
        }
    }

    /// Spruces row by row, far ones first. A clearing in the middle leaves room for the cabin.
    private mutating func drawForest() {
        var d = 0.0, n = 0
        while d <= 0.42 {
            let foot = horizon * (1 - 0.92 * d) - 0.01 * H, tall = H * (0.055 + 0.50 * d)
            var x = -tall * 0.3 * noise(Double(n), 2, 33)
            while x < W + tall * 0.2 {
                n += 1
                let r = noise(Double(n) * 1.37, 3, 35), u = x / W
                let open = d > 0.10 && u > 0.40 - 0.35 * (d - 0.25) && u < 0.80 + 0.30 * (d - 0.25)
                if !open { spruce(x, foot - H * 0.012 * r, tall * (0.62 + 0.6 * r), haze: max(0, 1 - 2.3 * d), n) }
                x += tall * (0.20 + 0.20 * noise(Double(n), 5, 39))
            }
            d += 0.045 + 0.10 * d
        }
    }

    private mutating func spruce(_ x: Double, _ foot: Double, _ tall: Double, haze: Double, _ seed: Int) {
        let half = tall * 0.19, list = haze > 0.72 ? 2 : haze > 0.34 ? 1 : 0, layers = max(4, min(11, tall / (7 * unit)))
        for j in 0..<max(1, Int(tall)) {
            let v = Double(j) / tall, y = Int(foot) + j
            for i in Int(-half - 2)...Int(half + 2) {
                let u = Double(i) / half, wobble = noise(Double(i) * 0.8 + 50, Double(j) * 0.35, seed) - 0.5
                // Branches hang down from the trunk in layers. `part` is 0 at the lower edge of a layer and 1 at its top.
                let place = v * layers + abs(u) * 0.75 + wobble * 0.55, part = place - place.rounded(.down)
                let reach = pow(1 - v, 0.86) * (1.05 - 0.45 * part) + wobble * 0.14
                if abs(u) > reach || v > 0.985 && i != 0 { continue }
                let side = 0.5 - 0.42 * u + 0.5 * wobble
                if part < 0.44 + 0.2 * wobble && v > 0.05 { base[Int(x) + i, y] = Valley.load[list].at(side + 0.35 * v, Int(x) + i, y) }
                else { base[Int(x) + i, y] = Valley.needles[list].at(0.75 * side - 0.5 * (part - 0.5), Int(x) + i, y) }
            }
        }
    }

    /// The open snow. The drifts get wider towards you, and rise to the right.
    private mutating func drawField() {
        for y in 0..<max(0, min(h, Int(horizon) + 1)) {
            let d = 1 - Double(y) / horizon
            for x in 0..<w {
                let u = Double(x) / W, e = d + 0.10 * (u - 0.5) * d, z = 1 / (e + 0.13)
                let roll = rough(Double(x) / H * z * 0.7, z * 1.9, 41) - 0.5, crest = sin(z * 5.4 + 6 * noise(Double(x) / H * 1.4, d * 2.2, 43))
                base[x, y] = Valley.snow.at(0.74 - 0.52 * pow(d, 1.5) + 0.40 * roll + 0.13 * crest * min(1, d * 4) + 0.10 * (u - 0.4), x, y)
            }
        }
    }

    private mutating func box(_ x: Double, _ y: Double, _ wide: Double, _ tall: Double, _ s: Shades, _ light: (Double, Double) -> Double) {
        for j in 0..<max(1, Int(tall)) { for i in 0..<max(1, Int(wide)) {
            let px = Int(x) + i, py = Int(y) + j
            base[px, py] = s.at(light(Double(i) / wide, Double(j) / tall), px, py)
        } }
    }

    /// The small thing to find: a cabin with its lamps on, and a mailbox with its flag up.
    private mutating func cabin(_ x: Double, _ y: Double) {
        let s = 2.0 * unit
        // Warm light on the snow in front of the windows.
        for wx in [-7.2, 6.8] { for j in 0..<Int(11 * s) {
            let far = Double(j) / (11 * s), half = s * (2.6 + 3.2 * far)
            for i in Int(-half)...Int(half) {
                let px = Int(x + (wx + 1.6 * far) * s) + i, py = Int(y) - 1 - j, k = (1 - far) * (1 - 0.5 * abs(Double(i)) / half)
                if Valley.half.at(k * 1.25, px, py) == 1 { base[px, py] = Valley.glow.at(k, px, py) }
            }
        } }
        box(x - 13 * s, y, 26 * s, 11 * s, Valley.wood) { _, v in 0.55 - 0.25 * v + ((v * 6).truncatingRemainder(dividingBy: 1) < 0.35 ? -0.35 : 0.1) } // logs
        for wx in [-9.6, 4.4] {
            box(x + (wx - 0.7) * s, y + 3 * s, 6.2 * s, 5.4 * s, Valley.wood) { _, _ in 0 }
            box(x + wx * s, y + 3.7 * s, 4.8 * s, 4 * s, Valley.lamp) { u, v in abs(u - 0.5) < 0.09 || abs(v - 0.5) < 0.1 ? 0 : 0.95 - 0.5 * v }
        }
        box(x - 2.4 * s, y, 4.4 * s, 7.6 * s, Valley.wood) { u, _ in u < 0.12 || u > 0.86 ? 0 : 0.95 }
        box(x + 6 * s, y + 15 * s, 3.4 * s, 9 * s, Valley.wood) { u, v in 0.3 + 0.4 * u + (v > 0.86 ? 0.4 : 0) } // chimney
        // The roof under a thick layer of snow, with icicles.
        for j in 0..<Int(11 * s) {
            let v = Double(j) / (11 * s), half = s * (17.5 - 6.5 * v)
            for i in Int(-half)...Int(half) {
                let px = Int(x) + i, py = Int(y + 10 * s) + j
                if v < 0.13 { base[px, py] = Valley.wood.at(0.1, px, py); continue }
                base[px, py] = Valley.snow.at(0.98 - 0.32 * (Double(i) / half + 1) * 0.5 - 0.28 * (1 - v) + 0.16 * (noise(Double(px) / (6 * unit), Double(py) / (3 * unit), 51) - 0.5), px, py)
            }
        }
        box(x + 5.6 * s, y + 24 * s, 4.2 * s, 1.6 * s, Valley.snow) { _, _ in 0.92 }
        // Smoke, standing in the cold air.
        for j in 0..<Int(44 * s) {
            let v = Double(j) / (44 * s), mid = x + 7.7 * s + 5 * s * sin(v * 4.2) * v + 9 * s * v * v, half = s * (1.1 + 4.6 * v)
            for i in Int(-half)...Int(half) {
                let px = Int(mid) + i, py = Int(y + 25.6 * s) + j, k = 1 - abs(Double(i)) / half
                if px >= 0, px < w, py < h, k * (1.15 - v) > 0.18 + 0.6 * noise(Double(px) / (4 * unit), Double(py) / (6 * unit), 53) * v + 0.3 * Double((px ^ py) & 1) { base[px, py] = Valley.peak.at(0.95 - 0.55 * v, px, py) }
            }
        }
        // The mailbox.
        let mx = x - 27 * s, my = y - 9 * s
        box(mx + 1.6 * s, my, 1.2 * s, 6 * s, Valley.wood) { _, _ in 0.4 }
        box(mx - 0.8 * s, my + 5.5 * s, 6 * s, 3.8 * s, Valley.red) { u, v in u < 0.25 ? 0 : 0.5 + 0.5 * v }
        box(mx - 1.2 * s, my + 9.2 * s, 6.8 * s, 1.2 * s, Valley.snow) { _, _ in 1 }
        box(mx + 5.2 * s, my + 7 * s, 0.7 * s, 4.6 * s, Valley.red) { _, _ in 1 }
        box(mx + 5.2 * s, my + 10.4 * s, 2.4 * s, 1.5 * s, Valley.red) { _, _ in 1 }
        box(mx - 2.6 * s, my + 6.4 * s, 2.2 * s, 1.7 * s, Valley.snow) { _, _ in 1 } // the letter
    }

    /// Where you stand: under a spruce, with its dark boughs above and at both sides, and shaded snow at your feet.
    private mutating func drawFrame() {
        func all() -> [UInt32] { (0..<w * h).map { base[$0 % w, $0 / w] } }
        let before = all()
        for x in 0..<w {
            let u = Double(x) / W, edge = H * (0.050 + 0.10 * pow(abs(u - 0.5) * 1.9, 2.4)) + 8 * unit * rough(Double(x) / (24 * unit), 1, 61)
            for y in 0..<max(0, min(h, Int(edge))) {
                let down = (edge - Double(y)) / (22 * unit)
                base[x, y] = Valley.dark.at(0.95 - 0.75 * down + 0.4 * (rough(Double(x) / (16 * unit), Double(y) / (5 * unit), 63) - 0.5), x, y)
            }
        }
        let c = H / 130
        for (x, y, a, long) in [(-6.0, 101.0, -24.0, 40.0), (-4, 122, -9, 66)] { bough(x * c, y * c, a, min(long * c, 0.36 * W)) }
        for (x, y, a, long) in [(5.0, 104.0, 205.0, 34.0), (4, 124, 190, 52)] { bough(W + x * c, y * c, a, min(long * c, 0.36 * W)) }
        frame = zip(before, all()).map { $0 != $1 }
    }

    /// One branch: a stem with twigs that hang from it, needles on every twig, and snow on top.
    private mutating func bough(_ x: Double, _ y: Double, _ angle: Double, _ long: Double) {
        let a = angle * .pi / 180, way = cos(a) > 0 ? 1.0 : -1.0, twigs = Int(long / (6 * unit))
        func stem(_ t: Double) -> (Double, Double) { (x + cos(a) * long * t, y + sin(a) * long * t - long * 0.13 * t * t) }
        for i in 0..<twigs { // from the trunk outwards, so outer twigs lie on top
            let t = Double(i) / Double(twigs), (sx, sy) = stem(t), r = noise(Double(i) * 1.7, 1, Int(long) + 71)
            let reach = long * (0.30 * (1 - t) + 0.07) * (0.7 + 0.6 * r), lean = -(78 - 40 * t - 14 * r) * .pi / 180
            for k in 0..<Int(reach) {
                let q = Double(k) / reach, wide = (1.4 + 3.6 * sin(.pi * min(1, q * 1.15 + 0.1))) * unit
                let cx = sx + way * cos(lean) * Double(k), cy = sy + sin(lean) * Double(k) + reach * 0.10 * q * q
                for m in Int(-wide)...Int(wide) {
                    let side = Double(m) / wide, speck = noise(cx * 0.9 + Double(m), cy * 0.9, 73) - 0.5
                    if abs(side) > 0.95 + 0.7 * speck { continue }
                    let px = Int(cx) + m, py = Int(cy) - abs(m) / 2
                    let snowy = way * side < -0.30 + 0.5 * speck && q < 0.25 + 0.55 * r
                    base[px, py] = snowy ? Valley.snow.at(0.10 + 0.24 * (1 - q), px, py) : Valley.dark.at(0.50 - 0.25 * q - 0.35 * side * way + 0.35 * speck, px, py)
                }
            }
        }
        for i in 0..<Int(long * 1.3) {
            let t = Double(i) / (long * 1.3), (sx, sy) = stem(t), cover = 3.4 * unit * (1 - 0.6 * t) * (0.45 + noise(Double(i) / (9 * unit), 2, Int(long) + 75))
            for k in -1..<max(1, Int(cover)) { base[Int(sx), Int(sy) + k] = k < 0 ? Valley.dark.at(0, 0, 0) : Valley.snow.at(0.20 + 0.32 * Double(k) / max(1, cover), Int(sx), Int(sy) + k) }
        }
    }

    /// Falling snow in three sizes. A flake walks down its own winding column, a few pixels at each step of the cycle.
    private mutating func drawSnow() {
        let steps = Cycle.steps
        for (size, pace, share, seed) in [(1, 1, 0.09, 81), (2, 2, 0.05, 82), (3, 3, 0.035, 83)] {
            let run = pace * steps, count = Int(Double(w * h) / Double(run) * share * 2)
            for n in 0..<count { // each flake falls through one run of the column, and then starts again at its top
                let r = { (k: Double) in noise(Double(n), k, seed) } // whole numbers, so the flakes are spread evenly
                let x0 = r(1) * W, y0 = (r(2) * 1.1) * H, start = Int(r(3) * 997)
                for k in 0..<steps {
                    let y = y0 - Double(k * pace), x = x0 + 5 * unit * sin(y / (23 * unit) + r(4) * 6)
                    for j in 0..<size { for i in 0..<size where size < 3 || i == 1 || j == 1 { // a near flake is a small cross
                        let px = Int(x) + i, py = Int(y) + j
                        if px < w, py < h, px >= 0, py >= 0, !frame[py * w + px] { base.fall(px, py, step: start + k, Valley.flake) }
                    } }
                }
            }
        }
    }
}
