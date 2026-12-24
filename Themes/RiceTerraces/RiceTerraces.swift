import AppKit

let riceTerraces = Theme(
    id: "rice-terraces", name: "Rice Terraces", icon: "mountain.2",
    mood: "The last light on flooded fields",
    ground: rgb(11, 14, 36),
    ink: rgb(255, 154, 94),
    animation: { Cycle(Terraces($0.size).base, Terraces.sky) },
    mascot: nil,
    bar: frogAndFirefly,
    vivid: true)

/// Flooded rice terraces at sunset, seen from under a palm. Only the water moves.
private struct Terraces {
    static let sky = Shades(0xffd27a, 0xffb765, 0xff9a5e, 0xf97f63, 0xe8686f, 0xcf587c, 0xb04c86, 0x8e438a, 0x6d3b88, 0x50347f, 0x3a2c70, 0x2a245e, 0x1d1b4b)
    static let cloudLit = Shades(0xb04c86, 0xd9607c, 0xf47c6c, 0xffa066, 0xffc678, 0xffe3a0)
    static let far = Shades(0x7d4a86, 0x93548a, 0xab608c, 0xc56f8a, 0xdd8088)
    static let mid = Shades(0x38285f, 0x47306d, 0x5a3a7a, 0x704683, 0x895489)
    static let grass = Shades(0x0b1626, 0x10242e, 0x163632, 0x1f4a35, 0x2f6238, 0x4a7d3b, 0x769a42, 0xb0b451, 0xe6cb68)
    static let dusk = Shades(0x1d1d44, 0x28294f, 0x323b57, 0x43505c, 0x5d6562, 0x86785f, 0xb98c66)
    static let dark = Shades(0x07091a, 0x0b0e24, 0x111731, 0x1a2140, 0x2a2c50, 0x4a3a60)
    static let roof = Shades(0x1c1228, 0x3a1f36, 0x6a3340, 0x9c4f45, 0xd07d50)
    static let lamp = Shades(0xff9a3c, 0xffc857, 0xfff0a8)

    private(set) var base: Pixels
    private var w: Int { base.w }
    private var h: Int { base.h }
    private let eye = 46.0, focal: Double, horizon: Double, unit: Double
    private static let step = 3.4

    /// Height of the land before it is cut into steps.
    private static func land(_ x: Double, _ z: Double) -> Double {
        let middle = 22 * sin(z / 95 + 0.6) + 8
        let side = abs(x - middle) / (x < middle ? 120 : 105)
        return 46 * side * side / (0.35 + side) + 15 * (rough(x / 70, z / 85, 4) - 0.35) + max(0, z - 210) * 0.075 + 2.2 * noise(x / 13, z / 16, 9)
    }

    init(_ size: CGSize) {
        base = Pixels(size)
        unit = Double(base.h) / 369
        focal = 1.48 * Double(base.h)
        horizon = 0.60 * Double(base.h)
        drawSky()
        drawLand()
        drawFrame()
    }

    private func skyShade(_ dx: Double, _ up: Double) -> Double { // direction to the side, and up, both 0 at the sunset
        let glow = exp(-((dx - 0.10) * (dx - 0.10)) / 0.16) * exp(-up * 3.2)
        return min(1, pow(max(0, up) * 1.72, 0.72)) + 0.17 - 0.20 * glow
    }

    private mutating func drawSky() {
        for y in 0..<h { for x in 0..<w {
            let dx = (Double(x) - Double(w) / 2) / focal, up = (Double(y) - horizon) / focal
            let t = skyShade(dx, up)
            base[x, y] = Terraces.sky.at(t, x, y)
            // Long thin clouds, lit from below.
            guard up > 0.02 else { continue }
            let sx = dx * 1.5 + up * 1.2, sy = up * 21 - dx * 2.2
            let c = rough(sx * 1.6 + 1.5 * noise(sx * 2, sy * 0.6, 31), sy + 0.8 * noise(sx * 5, sy, 33), 21), below = rough(sx * 1.6 + 1.5 * noise(sx * 2, (sy - 0.35) * 0.6, 31), sy - 0.35 + 0.8 * noise(sx * 5, sy - 0.35, 33), 21)
            let cover = c - 0.565 - max(0, up - 0.2) * 0.2
            if cover > 0 {
                let lit = 0.36 + (c - below) * 3.4 + 0.55 * exp(-up * 5) + 0.25 * exp(-(dx - 0.1) * (dx - 0.1) / 0.1)
                if cover * 14 > Double((x & 1) ^ (y & 1)) * 0.6 { base[x, y] = Terraces.cloudLit.at(lit - up * 0.8, x, y) }
            }
        } }
        // Two mountain ridges in the haze.
        for (shades, height, detail, seed, foot) in [(Terraces.far, 0.115, 3.4, 51, 0.0), (Terraces.mid, 0.062, 5.2, 61, -0.01)] {
            func top(_ dx: Double) -> Double {
                let ridge = 1 - abs(2 * rough(dx * detail + 7, 0.5, seed) - 1)
                return foot + height * (0.25 + 0.95 * ridge * ridge) + 0.012 * noise(dx * 60, 1, seed + 5)
            }
            for x in 0..<w {
                let dx = (Double(x) - Double(w) / 2) / focal, peak = top(dx)
                let last = Int(horizon + peak * focal)
                guard last >= 0 else { continue }
                for y in 0...min(h - 1, last) {
                    let up = (Double(y) - horizon) / focal, down = peak - up
                    let bend = dx * detail * 5 + 1.4 * noise(dx * 22, down * 34, seed + 7)
                    let fold = 1 - abs(2 * rough(bend + down * 13, down * 17, seed + 9) - 1) - 0.25
                    let slope = (top(dx + 0.012) - top(dx - 0.012)) / 0.024
                    base[x, y] = shades.at(0.42 + (fold - 0.5) * 1.5 + (dx < 0.1 ? slope : -slope) * -0.4 + down * 3.4, x, y)
                }
            }
        }
    }

    private mutating func drawLand() {
        var depth = [Float](repeating: 1e9, count: w * h)
        for x in 0..<w {
            let dx = (Double(x) - Double(w) / 2) / focal
            var top = -1, z = 34.0, last = Int.min
            while z < 620 {
                let px = dx * z, raw = Terraces.land(px, z) / Terraces.step, level = Int(raw.rounded(.down)), part = raw - Double(level)
                defer { last = level; z += max(0.10, z * z / (focal * eye) * 0.55) }
                // Behind nearer land even if it were the top of a bank, so its slope does not matter.
                guard Int(horizon + focal * (Double(level) * Terraces.step + 0.75 - eye) / z) > top else { continue }
                let slope = abs(Terraces.land(px + 0.7, z) - Terraces.land(px - 0.7, z)) / 1.4 + abs(Terraces.land(px, z + 0.7) - Terraces.land(px, z - 0.7)) / 1.4
                let fromEdge = part * Terraces.step / max(0.02, slope) // steps in from the edge of this terrace
                let bank = fromEdge < 1.3, ground = Double(level) * Terraces.step + (bank ? 0.75 : 0)
                let row = Int(horizon + focal * (ground - eye) / z)
                if row > top {
                    let haze = min(1, max(0, (z - 120) / 330))
                    for y in (top + 1)...min(h - 1, max(top + 1, row)) where y < h {
                        depth[y * w + x] = Float(z)
                        if bank || level != last || z > 360 {
                            let down = Double(row - y) / (focal * Terraces.step / z) // 0 at the top of the bank, 1 at its foot
                            let tuft = noise(Double(x) * 0.9, Double(y) * 0.45, 71) - 0.5
                            let lit = 0.80 - 0.62 * pow(min(1, max(0, down)), 0.55) + tuft * 0.34 + (rough(px / 16, z / 16, 73) - 0.5) * 0.5
                            let near = lit * (0.55 + 0.45 * min(1, z / 150))
                            let mix = haze * 2 + (rough(px / 30, z / 30, 74) - 0.5) * 0.5 + (noise(Double(x) * 0.9, Double(y) * 0.9, 76) - 0.5) * 0.35 // green, then dusk, then violet
                            let calm = near + (0.5 - near) * min(1, haze * 1.3) + (rough(px / 45, z / 45, 75) - 0.5) * haze * 1.2
                            base[x, y] = mix > 1.35 ? Terraces.mid.at(calm + 0.1, x, y) : mix > 0.42 ? Terraces.dusk.at(calm, x, y) : Terraces.grass.at(near, x, y)
                        } else {
                            // Water shows the sky above it, upside down, and the bank behind it.
                            let up = (eye - ground) / z, side = dx
                            let inner = rough(px / 9, z / 9, 77) - 0.5
                            let t = skyShade(side, up * 0.92) + inner * 0.10
                            let rice = fromEdge < 2.2 && noise(Double(x) * 0.7, Double(y) * 0.4, 79) > 0.55
                            if rice { base[x, y] = Terraces.grass.at(0.34 + haze * 0.3, x, y); continue }
                            let wave = z * 0.55 + 5 * noise(px / 11, z / 7, 81) + px * 0.10
                            base.cycle(x, y, t, Terraces.sky, turn: wave / (2 * .pi))
                        }
                    }
                    top = max(top, min(h - 1, row))
                    if top >= h - 1 { break }
                }
            }
        }
        // Palms and huts, far ones first.
        var things: [(x: Double, z: Double, hut: Bool, seed: Int)] = []
        for i in 0..<420 {
            let z = 112 + 360 * pow(noise(Double(i) * 1.7, 3, 91), 1.3), x = (noise(Double(i) * 2.3, 7, 92) - 0.5) * 1.5 * z
            let raw = Terraces.land(x, z) / Terraces.step, slope = abs(Terraces.land(x + 0.7, z) - Terraces.land(x - 0.7, z)) / 1.4
            if (raw - raw.rounded(.down)) * Terraces.step < 1.1 * max(0.1, slope) { things.append((x, z, false, i)) } // on a bank, not in the water
        }
        things += [(-34, 158, true, 1), (52, 205, true, 3), (63, 212, true, 4), (-78, 250, true, 5)]
        for t in things.sorted(by: { $0.z > $1.z }) {
            let raw = Terraces.land(t.x, t.z) / Terraces.step, ground = raw.rounded(.down) * Terraces.step + 0.7
            let sx = Double(w) / 2 + focal * t.x / t.z, sy = horizon + focal * (ground - eye) / t.z, size = focal / t.z
            guard sx > 2, sx < Double(w - 3), sy > 1, sy < Double(h - 2) else { continue }
            if Double(depth[Int(sy) * w + Int(sx)]) < t.z - 9 { continue } // hidden by land in front
            if t.hut { hut(sx, sy, size * 1.25) } else if rough(t.x / 40, t.z / 40, 95) > 0.47,
                !things.contains(where: { $0.hut && $0.z > t.z && abs($0.x / $0.z - t.x / t.z) < 0.075 }) { palm(sx, sy, size * (9 + 6 * noise(Double(t.seed), 1, 96)), t.seed, t.z) }
        }
    }

    private mutating func hut(_ x: Double, _ y: Double, _ s: Double) {
        let half = 4.2 * s, wall = 3.4 * s, top = 5.2 * s
        for j in 0..<Int(wall) { for i in Int(-half * 0.78)...Int(half * 0.78) {
            base[Int(x) + i, Int(y) + j] = Terraces.roof.at(0.10 + 0.25 * Double(i) / half + 0.1 * Double(i & 1), Int(x) + i, Int(y) + j)
        } }
        for j in 0..<Int(top) {
            let k = Double(j) / top, reach = half * (1.22 - 1.05 * k - 0.16 * sin(k * .pi))
            for i in Int(-reach)...Int(reach) { // steep thatched roof, brighter toward the sunset
                base[Int(x) + i, Int(y + wall * 0.82) + j] = Terraces.roof.at(0.42 + 0.42 * Double(i) / half + (noise(Double(i) * 0.9, Double(j) * 0.4, 97) - 0.5) * 0.5, Int(x) + i, j)
            }
        }
        let pane = max(1, Int(0.75 * s))
        for side in [-0.42, 0.30] { for j in 0..<max(2, Int(1.5 * s)) { for i in 0..<pane {
            base[Int(x + side * half) + i, Int(y + wall * 0.22) + j] = Terraces.lamp.at(0.35 + 0.4 * Double(j) / s, i, j)
        } } }
    }

    private mutating func palm(_ x: Double, _ y: Double, _ tall: Double, _ seed: Int, _ z: Double) {
        let lean = (noise(Double(seed), 4, 98) - 0.5) * 0.5, shades = z > 330 ? Terraces.mid : Terraces.grass
        var px = x, py = y
        for i in 0...Int(tall) {
            let k = Double(i) / tall
            px = x + lean * tall * k * k; py = y + Double(i)
            base[Int(px), Int(py)] = shades.at(0.12 + 0.2 * k, Int(px), Int(py))
            if tall > 34 { base[Int(px) + 1, Int(py)] = shades.at(0.45, Int(px) + 1, Int(py)) }
        }
        let count = 9
        for n in 0..<count {
            let a = (Double(n) + 0.5 * noise(Double(n), Double(seed), 94)) / Double(count) * 1.5 * .pi - 0.25 * .pi, reach = tall * (0.42 + 0.14 * noise(Double(n), Double(seed), 99))
            let steps = max(2, Int(reach * 1.5))
            for i in 0...steps {
                let k = Double(i) / Double(steps), fx = px + cos(a) * reach * k, fy = py + reach * (0.9 * sin(a) * k - 0.55 * k * k) + 1
                let hang = Int(tall * 0.10 * sin(k * .pi))
                for d in 0...max(0, hang) { base[Int(fx), Int(fy) - d] = shades.at(0.30 + 0.38 * cos(a) * k + 0.22 * sin(a) - 0.12 * Double(d), Int(fx), Int(fy) - d) }
            }
        }
    }

    /// The dark frame up close: the ledge you sit on and the leaves of your own palm.
    private mutating func drawFrame() {
        for x in 0..<w {
            let u = Double(x) / Double(w)
            let edge = Double(h) * (0.05 + 0.17 * pow(abs(u - 0.60) * 1.55, 2.3) + 0.028 * rough(u * 9, 1, 101))
            let blade = 15 * unit * pow(noise(Double(x) * 0.62 / unit, 2, 103), 2.6)
            for y in 0..<min(h, max(0, Int(edge + blade))) {
                let down = (edge + blade - Double(y)) / (30 * unit)
                let t = 0.95 - 1.5 * down + (noise(Double(x) * 0.7, Double(y) * 0.22, 105) - 0.5) * 0.8
                base[x, y] = Terraces.dark.at(max(t, 0.32 * rough(Double(x) / 9, Double(y) / 7, 107)), x, y)
            }
        }
        let W = Double(w), H = Double(h)
        frond((-0.03 * W, 1.03 * H), (0.40 * W, 0.86 * H), 0.12 * H, 1)
        frond((-0.05 * W, 0.98 * H), (0.17 * W, 0.56 * H), 0.12 * H, 2)
        frond((1.05 * W, 0.10 * H), (0.80 * W, 0.30 * H), 0.12 * H, 7)
    }

    private mutating func frond(_ a: (Double, Double), _ b: (Double, Double), _ sag: Double, _ seed: Int) {
        let c = ((a.0 + b.0) / 2, max(a.1, b.1) + sag), long = hypot(b.0 - a.0, b.1 - a.1), count = Int(long / (7.5 * unit))
        func spot(_ k: Double) -> (Double, Double) {
            ((1 - k) * (1 - k) * a.0 + 2 * k * (1 - k) * c.0 + k * k * b.0, (1 - k) * (1 - k) * a.1 + 2 * k * (1 - k) * c.1 + k * k * b.1)
        }
        for n in 0..<count { // leaflets, two at a time
            let k = Double(n) / Double(count), p = spot(k), q = spot(k + 0.01), dir = atan2(q.1 - p.1, q.0 - p.0)
            for side in [-1.0, 1.0] {
                let size = long * 0.33 * sin(.pi * (0.10 + 0.86 * k)) * (0.8 + 0.4 * noise(Double(n), side, seed)), turn = dir + side * (1.02 - 0.5 * k)
                let steps = Int(size * 1.4)
                guard steps > 1 else { continue }
                for i in 0...steps {
                    let m = Double(i) / Double(steps), x = p.0 + cos(turn) * size * m, y = p.1 + sin(turn) * size * m - size * 0.55 * m * m
                    let wide = 2.9 * unit * pow(sin(.pi * min(1, 0.12 + 0.88 * m)), 0.8)
                    for j in Int(-wide)...Int(wide) { base[Int(x), Int(y) + j] = Terraces.dark.at(0.10 + 0.5 * Double(j) / max(1, wide) + 0.22 * m, Int(x), Int(y) + j) }
                }
            }
        }
        for i in 0...Int(long * 2) { let p = spot(Double(i) / long / 2); base[Int(p.0), Int(p.1)] = Terraces.dark.at(0.9, Int(p.0), Int(p.1)); base[Int(p.0), Int(p.1) - 1] = Terraces.dark.at(0.3, Int(p.0), Int(p.1)) }
    }
}
