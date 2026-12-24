import AppKit

/// The vivid sister of Amazon Canopy Rain. No character, as in the first one: you sit in the tree yourself.
let amazonAfterRain = Theme(
    id: "amazon-after-rain", name: "Amazon After Rain", icon: "tree",
    mood: "The rain has just stopped, and the forest steams",
    ground: rgb(6, 24, 22),
    ink: rgb(130, 200, 170),
    animation: { Cycle(Canopy($0.size).base, Canopy.water) },
    mascot: nil,
    bar: slothAndToucan,
    vivid: true)

/// The view from the top of a tall tree: a wide river, trees of many heights, mist between them. Only the river moves.
private struct Canopy {
    static let sky = Shades(0xf2f5d8, 0xdcefd2, 0xc0e3cd, 0xa0d3c6, 0x80c0bd, 0x64abb1, 0x4c95a3, 0x3a7e93, 0x2d6881, 0x24546f, 0x1d435d)
    static let cloud = Shades(0x6fb2b5, 0x8fc6c1, 0xb2d9cc, 0xd3ead6, 0xeef6e2, 0xfdfcee)
    static let water = Shades(0xe6f3d6, 0xc2e4cf, 0x9bd1c2, 0x76bbb2, 0x57a39f, 0x3f8b8c, 0x2f7378, 0x245d64, 0x1b4950, 0x14383f)
    /// The same leaves from near to far. Mist and distance move a leaf along this list.
    static let leaves = [
        Shades(0x0a2620, 0x10372a, 0x184b33, 0x25643b, 0x3c8044, 0x639e4b, 0x98bd58, 0xcfdb78),
        Shades(0x133b38, 0x1b4d42, 0x27634b, 0x3a7c54, 0x59985f, 0x86b46e, 0xb5cc86),
        Shades(0x275c5c, 0x337062, 0x46866c, 0x629f79, 0x87b78b, 0xaecda0),
        Shades(0x4d8c88, 0x629f91, 0x7db29d, 0x9cc6ac, 0xbad8bc),
        Shades(0x86bdb2, 0x9ccbb9, 0xb4d9c3, 0xcce5cd)]
    static let far = Shades(0, 1, 2, 3, 4) // not colors: which of the lists above
    static let wood = Shades(0x1c2a28, 0x334038, 0x55594a, 0x807a60, 0xaea17e)
    static let roof = Shades(0x2a2420, 0x4a3a2b, 0x74573a, 0xa17f50)
    static let lamp = Shades(0xff9f45, 0xffc861, 0xfff0b0)
    static let dark = Shades(0x04110f, 0x071c18, 0x0b2a22, 0x113b2c, 0x1b5238, 0x2f7046)

    private(set) var base: Pixels
    private var w: Int { base.w }
    private var h: Int { base.h }
    private let W: Double, H: Double, horizon: Double, unit: Double // `unit` is one pixel on a MacBook

    init(_ size: CGSize) {
        base = Pixels(size)
        W = Double(base.w)
        H = Double(base.h)
        unit = H / 369
        horizon = 0.53 * H
        drawSky()
        drawFloor()
        drawTrees()
        drawFrame()
    }

    /// How near a row is: 0 at the horizon, 1 at the bottom.
    private func near(_ y: Double) -> Double { min(1, max(0, (horizon - y) / horizon)) }

    /// Middle and half width of the river, the same bends as in Amazon Canopy Rain.
    private func river(_ d: Double) -> (Double, Double) {
        (W * (0.48 + 0.15 * sin(0.3 + 6.6 * pow(d, 0.6)) * (0.6 + 0.4 * d)), W * (0.022 + 0.25 * pow(d, 1.05)))
    }

    /// Thin banks of mist, thickest far away.
    private func mist(_ x: Double, _ y: Double) -> Double {
        if y > horizon { return 0 }
        let d = near(y), bank = rough(x / (95 * unit) + 3, y / (17 * unit), 41)
        return min(0.38, max(0, bank - 0.52) * 2.8) * (1 - 0.7 * d)
    }

    private mutating func leaf(_ x: Int, _ y: Int, _ light: Double, _ haze: Double) {
        base[x, y] = Canopy.leaves[Int(Canopy.far.at(haze, x + 1, y + 2))].at(light, x, y)
    }

    private mutating func drawSky() {
        for y in max(0, Int(horizon) - 2)..<h { for x in 0..<w {
            let up = (Double(y) - horizon) / (H - horizon), side = Double(x) / W - 0.60
            let glow = exp(-side * side / 0.05) * exp(-up * 3.4)
            base[x, y] = Canopy.sky.at(0.10 + 0.86 * pow(max(0, up), 0.8) - 0.14 * glow + 0.05 * side * side, x, y)
            // The last of the storm drifting off, lit from the gap over the river.
            let u = side * W / H
            func body(_ v: Double) -> Double { rough(u * 2.1 + 0.6 * noise(u * 5, v * 9, 13), v * 6.5, 11) - 0.53 - 0.5 * abs(v - 0.30) }
            let thick = body(up)
            if thick > 0, up > 0.03, thick * 26 > 0.4 + Double((x ^ y) & 1) * 0.5 {
                let lit = 0.20 + (thick - body(up + 0.03)) * 3.6 + 0.24 * glow - 0.12 * up + 0.14 * exp(-side * side / 0.1) + 0.3 * (rough(u * 7, up * 26, 15) - 0.5)
                base[x, y] = Canopy.cloud.at(lit, x, y)
            }
        } }
        // Forested hills on the horizon.
        for (tall, wave, haze, seed) in [(0.075, 2.2, 1.0, 21), (0.04, 3.6, 0.86, 25)] {
            for x in 0..<w {
                let u = Double(x) / H, top = horizon + H * tall * (0.15 + 1.1 * rough(u * wave, 1, seed)) + 2.2 * unit * noise(Double(x) / (3.4 * unit), 2, seed + 2)
                for y in max(0, Int(horizon) - 3)..<max(Int(horizon), min(h, Int(top))) {
                    let down = (top - Double(y)) / (H * tall)
                    leaf(x, y, 0.62 - 0.35 * down + 0.5 * (rough(u * 16, Double(y) / (9 * unit), seed + 3) - 0.5), haze + 0.25 * down)
                }
            }
        }
    }

    /// The river, and the shade under the trees on both sides.
    private mutating func drawFloor() {
        for y in 0..<max(0, min(h, Int(horizon))) {
            let d = near(Double(y)), (middle, half) = river(d), z = 1 / (d + 0.05)
            for x in 0..<w {
                let off = abs(Double(x) - middle), u = (Double(x) - middle) / H
                if off < half {
                    let bank = exp(-(half - off) / (H * (0.008 + 0.05 * d))) // the trees mirrored along the edge
                    let ripple = noise(u * z * 5 + 40, z * 9, 31) - 0.5, gleam = exp(-pow(u / (0.05 + 0.16 * d), 2)) * exp(-d * 1.3)
                    let tone = 0.12 + 0.66 * pow(d, 0.7) + 0.42 * bank - 0.16 * gleam + 0.13 * ripple
                    let flow = z * 7.5 + 1.5 * noise(u * z * 3.2, z * 5, 33) + u * z * 0.35
                    base.cycle(x, y, tone, Canopy.water, turn: flow)
                } else { leaf(x, y, 0.10 + 0.1 * noise(Double(x) / 3, Double(y) / 3, 35), 0.85 - 1.1 * d + mist(Double(x), Double(y))) }
            }
        }
    }

    /// A treetop built from tufts of leaves, back ones first. Light comes from the upper left.
    private mutating func crown(_ x: Double, _ y: Double, _ wide: Double, _ tall: Double, _ haze: Double, _ seed: Int, bright: Double = 0) {
        let count = max(5, min(26, Int(6 + wide / unit * 0.62)))
        var tufts: [(x: Double, y: Double, r: Double)] = []
        for i in 0..<count {
            let a = Double(i) * 2.399, k = sqrt((Double(i) + 0.5) / Double(count)) // spread evenly over the crown
            tufts.append((cos(a) * k * 0.80, sin(a) * k * 0.80, 0.30 + 0.16 * noise(Double(i), 1, seed)))
        }
        for t in tufts.sorted(by: { $0.y > $1.y }) {
            let cx = x + t.x * wide, cy = y + t.y * tall, rx = max(1, t.r * wide), ry = max(1, t.r * (tall * 0.6 + wide * 0.4) * 0.85)
            for j in Int(-ry - 1)...Int(ry + 1) { for i in Int(-rx - 1)...Int(rx + 1) {
                let u = Double(i) / rx, v = Double(j) / ry, px = Int(cx) + i, py = Int(cy) + j
                guard px >= 0, px < w, py >= 0, py < h else { continue }
                let speck = noise(Double(px) * 0.75, Double(py) * 0.75, seed + 3) - 0.5
                if u * u + v * v > 1 + speck * 0.7 { continue }
                let light = 0.40 + bright + 0.22 * v - 0.13 * u + 0.32 * t.y - 0.15 * t.x + speck * 0.34
                leaf(px, py, light, haze + mist(Double(px), Double(py)) - 0.10 * (v + t.y))
            } }
        }
    }

    private mutating func drawTrees() {
        // The tall ones: how near, how far across, how high above the horizon and how wide. Four are the ones in Amazon Canopy Rain.
        let cell = H / 130
        var giants = [(0.07, 0.22, 3.5, 4.5), (0.10, 0.36, 5.0, 5.5), (0.12, 0.81, 4.0, 5.0), (0.16, 0.70, 8.0, 7.0), (0.30, 0.15, 14.0, 11.0), (0.42, 0.87, 18.0, 14.0)][...]
        var d = 0.0, n = 0
        while d <= 1.1 {
            while let g = giants.first, g.0 <= d { giant(g.0, g.1 * W, horizon + g.2 * cell, g.3 * cell, n); giants.removeFirst() }
            let foot = horizon * (1 - d), size = cell * (1.9 + 8.6 * d), haze = max(0, 0.86 - 1.25 * d)
            var x = -size * noise(Double(n), 5, 51)
            while x < W + size {
                n += 1
                let r = { (k: Double) in noise(Double(n) * 1.37, k * 3.1, 53) }
                let wide = size * (0.72 + 0.62 * r(1)), lift = size * 1.5 * r(2)
                let clear = [0, lift, lift + wide].allSatisfy { up in // never on the water, never hiding a bend
                    let (middle, half) = river(near(foot + up))
                    return foot + up >= horizon || abs(x - middle) > half + wide * 0.75
                }
                if clear { crown(x, foot + lift, wide, wide * (0.66 + 0.25 * r(3)), haze, n, bright: 0.18 * (r(4) - 0.5)) }
                x += wide * (1.05 + 0.45 * r(5))
            }
            // Bushes along both banks, down to the water.
            for step in 0..<3 {
                let e = d + (0.045 + 0.10 * d) * Double(step) / 3, y = horizon * (1 - e), (middle, half) = river(e), small = size * 0.42
                for side in [-1.0, 1.0] { for k in 0..<(d < 0.3 ? 4 : 2) {
                    n += 1
                    let wide = small * (0.75 + 0.5 * noise(Double(n), 9, 55))
                    crown(middle + side * (half + small * (0.75 + 1.25 * Double(k))), y + small * 0.3 * Double(k), wide, wide * 0.7, haze, n, bright: -0.05)
                } }
            }
            if d < 0.36, d + 0.045 + 0.10 * d >= 0.36 { hut(0.355) }
            d += 0.045 + 0.10 * d
        }
    }

    private mutating func giant(_ d: Double, _ x: Double, _ y: Double, _ wide: Double, _ seed: Int) {
        let foot = horizon * (1 - d), haze = max(0, 0.72 - 1.35 * d), thick = max(1, wide * 0.075)
        func limb(_ a: (Double, Double), _ b: (Double, Double), _ from: Double, _ to: Double) {
            let steps = Int(hypot(b.0 - a.0, b.1 - a.1) * 1.5) + 1
            for i in 0...steps {
                let k = Double(i) / Double(steps), half = from + (to - from) * k
                let px = a.0 + (b.0 - a.0) * k, py = a.1 + (b.1 - a.1) * k
                for j in Int(-half)...Int(half) {
                    let bark = 0.62 - 0.42 * Double(j) / max(1, half) + 0.3 * (noise(px + Double(j), py * 0.22, 61) - 0.5) + 0.55 * haze
                    base[Int(px) + j, Int(py)] = Canopy.wood.at(bark, Int(px) + j, Int(py))
                }
            }
        }
        let fork = y - wide * 0.72
        limb((x, foot), (x, fork), thick * 1.35, thick)
        crown(x - wide * 0.52, y - wide * 0.50, wide * 0.42, wide * 0.20, haze, seed + 901)
        crown(x + wide * 0.56, y - wide * 0.34, wide * 0.44, wide * 0.21, haze, seed + 902)
        for (dx, dy) in [(-0.50, -0.46), (0.52, -0.30), (-0.22, 0.0), (0.20, 0.05)] { limb((x, fork), (x + dx * wide, y + dy * wide), thick * 0.7, thick * 0.35) }
        crown(x, y, wide, wide * 0.38, haze, seed + 903, bright: 0.06)
        for i in 0..<5 { // lianas
            let lx = Int(x + (noise(Double(i), 7, seed) - 0.5) * wide * 1.5), long = wide * (0.25 + 0.5 * noise(Double(i), 8, seed))
            for j in 0..<Int(long) { leaf(lx, Int(y - wide * 0.22) - j, 0.18, haze) }
        }
        crown(x - wide * 0.30, foot, wide * 0.55, wide * 0.36, haze, seed + 904, bright: -0.06) // bushes hide the foot
        crown(x + wide * 0.45, foot - 2, wide * 0.45, wide * 0.32, haze, seed + 905, bright: -0.06)
    }

    /// The small thing to find: a house on stilts at the water, with its lamp on.
    private mutating func hut(_ d: Double) {
        let y = horizon * (1 - d), (middle, half) = river(d), s = 2.1 * unit, x = middle + half + 2.5 * s
        for leg in [-3.2, -1.0, 1.2, 3.4] { for j in 0..<Int(3.4 * s) { base[Int(x + leg * s), Int(y) + j] = Canopy.roof.at(0.1, 0, 0) } }
        for j in 0..<Int(3.2 * s) { for i in Int(-3.8 * s)...Int(3.8 * s) {
            base[Int(x) + i, Int(y + 3 * s) + j] = Canopy.roof.at(j == 0 ? 0.9 : 0.42 - 0.05 * Double(i) / s + 0.12 * Double(i & 1), Int(x) + i, j)
        } }
        for j in 0..<Int(3.6 * s) {
            let k = Double(j) / (3.6 * s), reach = s * (5.4 - 3.6 * k)
            for i in Int(-reach)...Int(reach) { base[Int(x) + i, Int(y + 6 * s) + j] = Canopy.roof.at(0.78 - 0.3 * Double(i) / reach + 0.5 * (noise(Double(i) * 0.9, Double(j) * 0.4, 65) - 0.5), Int(x) + i, j) }
        }
        for side in [-2.3, 0.9] { for j in 0..<max(2, Int(1.6 * s)) { for i in 0..<max(2, Int(1.3 * s)) {
            base[Int(x + side * s) + i, Int(y + 3.8 * s) + j] = Canopy.lamp.at(0.35 + 0.5 * Double(j) / (1.6 * s), i, j)
        } } }
    }

    /// Your own tree: a dark mass of leaves below, and big leaves reaching in from both corners.
    private mutating func drawFrame() {
        for x in 0..<w {
            let u = Double(x) / W, edge = H * (0.045 + 0.10 * pow(abs(u - 0.47) * 1.8, 2.2)) + 9 * unit * rough(Double(x) / (15 * unit), 1, 71)
            for y in 0..<max(0, min(h, Int(edge))) {
                let down = (edge - Double(y)) / (26 * unit)
                base[x, y] = Canopy.dark.at(0.62 - 0.55 * down + 0.5 * (rough(Double(x) / (7 * unit), Double(y) / (5 * unit), 73) - 0.5), x, y)
            }
        }
        let cell = H / 130, degrees = Double.pi / 180
        for (x, y, angle, long) in [(-3.0, 14.0, 62.0, 30.0), (-4, 6, 38, 42), (-4, 0, 14, 42)] { blade(x * cell, y * cell, angle * degrees, long * cell) }
        for (x, y, angle, long) in [(3.0, 16.0, 116.0, 32.0), (4, 7, 142, 46), (4, 0, 166, 46)] { blade(W + x * cell, y * cell, angle * degrees, long * cell) }
    }

    private mutating func blade(_ x: Double, _ y: Double, _ angle: Double, _ long: Double) {
        let half = long * 0.19, reach = Int(long) + 3
        for c in max(0, Int(x) - reach)...max(0, min(w - 1, Int(x) + reach)) { for r in max(0, Int(y) - reach)...max(0, min(h - 1, Int(y) + reach)) {
            let dx = Double(c) - x, dy = Double(r) - y
            let t = (dx * cos(angle) + dy * sin(angle)) / long, s = dy * cos(angle) - dx * sin(angle) + long * 0.10 * t * t * (cos(angle) > 0 ? 1 : -1)
            guard t > 0, t < 1 else { continue }
            let edge = half * sin(.pi * pow(t, 0.75)), off = abs(s)
            if off > edge { continue }
            let upper = s * cos(angle) > 0, vein = (t * long - off * 0.9).truncatingRemainder(dividingBy: 7 * unit) < 1.1 * unit
            var light = upper ? 0.62 : 0.30
            light += 0.16 * t - 0.25 * off / max(1, half) + (vein ? -0.18 : 0)
            if off < 0.8 * unit { light = 1 } else if off > edge - 1.2 { light = upper ? 0.95 : 0.55 }
            base[c, r] = Canopy.dark.at(light, c, r)
        } }
    }
}
