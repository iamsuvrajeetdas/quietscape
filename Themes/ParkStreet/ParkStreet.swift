import AppKit

let parkStreet = Theme(
    id: "park-street", name: "Park Street Vivid", icon: "moon.stars",
    mood: "Christmas lights and the biggest moon of the year",
    ground: rgb(11, 16, 38),
    rim: [0xffb04a, 0xff7a5c, 0xf25fa0, 0x8f6bf5, 0xf25fa0, 0xff7a5c],
    animation: { Cycle(Lights($0).p, Lights.bulbs) },
    bar: lightsBehindHim)

/// Park Street in Kolkata at Christmas, looking up from the middle of the road. Only the lights move.
private struct Lights {
    static let sky = Shades(0x0b1026, 0x0f1832, 0x142241, 0x1a2f54, 0x233f69, 0x305380, 0x436b97, 0x5f89ad, 0x86a9c0, 0xb4cbce)
    static let warm = Shades(0x1d1d3d, 0x35294c, 0x573a59, 0x835260, 0xb3755b, 0xd89f5e, 0xf2cb84)
    static let cloud = Shades(0x223a62, 0x35527c, 0x54749a, 0x7f9db4, 0xb0c5c9, 0xe2e6d3)
    static let moon = Shades(0xb7b9aa, 0xcdc9b0, 0xdfd8ba, 0xeee6c7, 0xf8f1d6, 0xfffbea)
    static let leaves = Shades(0x081222, 0x0c1c2e, 0x11293a, 0x183a48, 0x234f55, 0x366a62, 0x568870, 0x85aa86)
    static let lit = Shades(0x3b3430, 0x6a4f35, 0xa1753c, 0xd8a950) // leaves next to a bulb
    static let dark = Shades(0x04070f, 0x070c18, 0x0b1423, 0x111f30, 0x1a2f40)
    /// Three shades for each color of bulb, so a bulb breathes within its own color.
    static let bulbs = Shades(0xc27f30, 0xe8a648, 0xffd074, 0xc9bc98, 0xecdfb8, 0xfff8e0, 0x3f9470, 0x62bc8e, 0x8ee4b0, 0xba4f5c, 0xe07076, 0xff9c94)
    enum Tint: Int { case gold, white, green, rose }

    private struct Bulb { let x: Int, y: Int, size: Int, d: Double, tint: Tint, turn: Double, shine: Double }
    private(set) var p: Pixels
    private let W: Double, H: Double, unit: Double, f: Double
    private let moonAt: (x: Double, y: Double, r: Double)
    private var bulbs: [Bulb] = [], glow: [Float]
    private static let tilt = 38 * Double.pi / 180, stand = (x: 0.9, y: 1.6)

    init(_ size: CGSize) {
        p = Pixels(size)
        W = Double(p.w); H = Double(p.h); unit = H / 369; f = 0.75 * H
        moonAt = (W * 0.5, H * 0.565, min(H * 0.178, W * 0.36))
        glow = [Float](repeating: 0, count: p.w * p.h)
        hang()
        shine()
        paintSky()
        paintMoon()
        paintStreet()
    }

    /// From metres on the street to pixels: x across, y up, z down the road. `d` is the distance.
    private func spot(_ x: Double, _ y: Double, _ z: Double) -> (x: Double, y: Double, d: Double) {
        let a = Lights.tilt, up = y - Lights.stand.y, d = max(0.5, z * cos(a) + up * sin(a))
        return (W / 2 + (x - Lights.stand.x) / d * f, H * 0.5 + (up * cos(a) - z * sin(a)) / d * f, d)
    }

    // MARK: Where the lights hang

    private mutating func bulb(_ x: Double, _ y: Double, _ z: Double, _ tint: Tint, _ size: Double, turn: Double, shine: Double) {
        let q = spot(x, y, z)
        guard q.x > -40, q.x < W + 40, q.y > -40, q.y < H + 40 else { return }
        bulbs.append(Bulb(x: Int(q.x), y: Int(q.y), size: max(1, Int((size * f / q.d).rounded())), d: q.d, tint: tint, turn: turn, shine: shine))
    }

    private typealias Garland = (z: Double, l: Double, r: Double, sag: Double, tint: Tint)
    /// The one with the owl. The others are the net of small lights above the street.
    private static let garlands: [Garland] = [(8, 10.7, 9.4, 2.0, .gold)]

    /// Height of a garland at `u`, from -1 at the left tree to 1 at the right one. Past a tree it hangs on to the next one.
    private func drop(_ g: Garland, _ u: Double) -> Double {
        let at = min(1, max(-1, u)), part = abs(u) > 1 ? abs(u) - 2 : u
        return g.l + (g.r - g.l) * (at + 1) / 2 - g.sag * (1 - part * part)
    }

    /// The two ends hang at different trees, so a garland crosses the road at a slant.
    private static func along(_ g: Garland, _ u: Double) -> Double { g.z * (1 + 0.09 * min(1, max(-1, u)) * (g.l > g.r ? 1 : -1)) }

    private typealias Point = (x: Double, y: Double)

    /// A tube of light through these points of the picture, or a row of dots with a larger `gap`. The light runs along it.
    private mutating func trace(_ points: [Point], _ d: Double, _ tint: Tint, gap: Double = 1, shine: Double = 0.25) {
        var gone = 0.0, next = 0.0
        for (a, b) in zip(points, points.dropFirst()) {
            let long = hypot(b.x - a.x, b.y - a.y)
            while next <= gone + long {
                let t = long > 0 ? (next - gone) / long : 0, x = a.x + (b.x - a.x) * t, y = a.y + (b.y - a.y) * t
                if x > -40, x < W + 40, y > -40, y < H + 40 { bulbs.append(Bulb(x: Int(x), y: Int(y), size: 1, d: d, tint: tint, turn: next / (40 * unit), shine: shine)) }
                next += max(1, gap * unit)
            }
            gone += long
        }
    }

    /// Something that hangs or stands at a place on the street and faces you. Sizes are in metres.
    private struct Sign { let x: Double, y: Double, d: Double, scale: Double
        func at(_ q: Point) -> Point { (x + q.x * scale, y + q.y * scale) }
    }
    private func sign(_ x: Double, _ y: Double, _ z: Double) -> Sign { let q = spot(x, y, z); return Sign(x: q.x, y: q.y, d: q.d, scale: f / q.d) }

    private mutating func star(_ s: Sign, _ r: Double, _ tint: Tint, up: Double = 0) {
        trace((0...10).map { let a = Double($0) * .pi / 5 + .pi / 2, q = $0 % 2 == 0 ? r : r * 0.45; return s.at((q * cos(a), up + q * sin(a))) }, s.d, tint)
    }

    /// A fir tree of light: steps on both sides, rows of small dots inside and a star on top.
    private mutating func fir(_ s: Sign, _ tall: Double, _ wide: Double, _ tint: Tint, steps: Int, dots: Double) {
        let one = tall / Double(steps)
        for n in 1...steps {
            let low = tall - Double(n) * one, half = wide * (0.25 + 0.75 * Double(n) / Double(steps)), neck = n == 1 ? 0 : half * 0.42, sag = one * 0.16
            for way in [-1.0, 1] { trace([(neck * way, low + one), (half * 0.62 * way, low + one * 0.38), (half * way, low)].map(s.at), s.d, tint) }
            trace((0...8).map { let u = Double($0) / 4 - 1; return s.at((half * u, low - sag * (1 - u * u))) }, s.d, tint)
            var up = dots * unit / s.scale
            while up < one * 0.95 {
                let k = up / one, w = (k < 0.38 ? half * (1 - k) : half * 0.62 + (neck - half * 0.62) * (k - 0.38) / 0.62) - unit / s.scale
                if w > 0 { trace([(-w, low + up), (w, low + up)].map(s.at), s.d, tint, gap: dots, shine: 0.12 * dots) }
                up += dots * unit / s.scale
            }
        }
        star(s, max(tall * 0.075, 3 * unit / s.scale), .gold, up: tall * 1.05)
    }

    /// Two bells under a bow.
    private mutating func bells(_ s: Sign, _ size: Double, _ tint: Tint) {
        let bell: [Point] = [(-0.62, -1.15), (-0.44, -0.95), (-0.38, -0.5), (-0.22, -0.18), (0, -0.08), (0.22, -0.18), (0.38, -0.5), (0.44, -0.95), (0.62, -1.15), (-0.62, -1.15)]
        for way in [-1.0, 1] {
            let lean = way * 0.55
            func turned(_ q: Point) -> Point { s.at((size * (q.x * cos(lean) - q.y * sin(lean)), size * (q.x * sin(lean) + q.y * cos(lean)))) }
            trace(bell.map(turned), s.d, tint)
            trace((0...8).map { let a = Double($0) * .pi / 4; return turned((0.14 * cos(a), -1.29 + 0.14 * sin(a))) }, s.d, tint)
            for row in 1...4 { let y = -1.15 + Double(row) * 0.2, half = 0.50 - Double(row) * 0.05; trace([(-half, y), (half, y)].map(turned), s.d, tint, gap: 3, shine: 0.4) }
            trace((0...12).map { let a = Double($0) * .pi / 6; return s.at((size * way * 0.36 * (1 - cos(a)), size * (0.10 + 0.13 * (1 - cos(a)) + 0.24 * sin(a)))) }, s.d, tint)
        }
    }

    private mutating func hang() {
        let g = Lights.garlands[0]
        for i in -44...88 { let u = Double(i) / 22 - 1; bulb(u * 10.5, drop(g, u), Lights.along(g, u), g.tint, 0.10, turn: Double(i) / 9, shine: 0.6) }

        // The net of small lights over the whole street, one string behind the other.
        for n in 0..<26 {
            let z = 2.0 * pow(1.15, Double(n)), sag = 1.7 + 0.4 * noise(Double(n), 1, 57), tip = 9.9 + 0.5 * noise(Double(n), 2, 57)
            trace((-90...90).map { let u = Double($0) / 30, part = abs(u) > 1 ? abs(u) - 2 : u, q = spot(u * 10.5, tip - sag * (1 - part * part), z); return (q.x, q.y) },
                  spot(0, 9, z).d, .white, gap: max(3, 7.5 - Double(n) * 0.25), shine: 0.35)
        }

        // The arch: a wavy ribbon that carries fir trees, with a great burst of light in the middle.
        let z = 17.0, d = spot(0, 7, z).d
        func ribbon(_ u: Double) -> Double { 6.0 + 1.0 * cos(u * .pi / 2) + 0.28 * sin(u * 8) }
        func place(_ x: Double, _ y: Double) -> Point { let q = spot(x, y, z); return (q.x, q.y) }
        for row in 0..<4 { trace((0...60).map { let u = Double($0) / 30 - 1; return place(u * 8.2, ribbon(u) + Double(row) * 0.16) }, d, row == 0 || row == 3 ? .white : .gold, gap: row == 0 || row == 3 ? 1 : 2, shine: 0.35) }
        for i in 0..<14 where i != 6 && i != 7 {
            let u = (Double(i) + 0.5) / 7 - 1, tall = 1.15 + 0.65 * noise(Double(i), 3, 61)
            fir(sign(u * 8.0, ribbon(u) + 0.75, z), tall, tall * 0.36, i % 3 == 1 ? .green : .gold, steps: 3, dots: 2)
        }
        let sun = sign(0, 8.9, z)
        for i in 0..<28 { let a = Double(i) / 28 * 2 * .pi, long = i % 7 == 0 ? 2.0 : i % 2 == 0 ? 1.5 : 1.1
            trace([(0.28 * cos(a), 0.28 * sin(a)), (long * cos(a), long * sin(a))].map(sun.at), d, i % 2 == 0 ? .gold : .white, gap: i % 2 == 0 ? 1 : 2, shine: 0.4) }
        // Its two posts are ribbons of red and green.
        for way in [-1.0, 1] { for (k, tint) in [Tint.rose, .rose, .white, .green].enumerated() {
            trace((0...30).map { let t = Double($0) / 30; return place(way * (8.1 + 0.4 * sin(t * 9) + Double(k) * 0.17), 0.4 + t * 5.6) }, d, tint) } }

        // Tall trees of light, bells and stars.
        fir(sign(9.9, 3.1, 14.5), 4.7, 1.75, .green, steps: 5, dots: 3)
        fir(sign(-9.4, 3.0, 16), 4.8, 1.7, .green, steps: 5, dots: 3)
        bells(sign(-6.6, 10.2, 5.8), 1.0, .gold); bells(sign(8.2, 9.7, 7), 0.9, .white); bells(sign(-5.0, 9.0, 12.5), 0.8, .white)
        for (x, y, z, r, tint) in [(-3.9, 10.2, 5.0, 0.42, Tint.white), (5.0, 9.8, 5.4, 0.42, .gold), (-7.6, 8.7, 11, 0.5, .gold), (6.6, 8.9, 12.6, 0.5, .gold)] { star(sign(x, y, z), r, tint) }

        // Strings that fall from the branches like rain, and small lights in the crowns.
        for t in Lights.trees where t.z < 40 {
            for n in 0..<9 { let r = { (k: Double) in noise(Double(n) * 1.9, Double(t.n) + k * 0.37, 51) }, x = t.x + (Double(n) / 8 - 0.5) * t.wide * 1.7, long = Int(14 + 20 * r(1))
                for i in 0..<long { bulb(x, 8.2 + 0.8 * r(2) - Double(i) * 0.19, t.z - 1.5, n % 3 == 0 ? .gold : .white, 0.03, turn: Double(i) / 20 + r(3), shine: 0.5) } }
            for i in 0..<60 {
                let a = Double(i) * 2.399, k = sqrt((Double(i) + 0.5) / 60), r = noise(Double(i), Double(t.n), 53)
                bulb(t.x + cos(a) * k * t.wide, 9.8 + sin(a) * k * t.wide * 0.80, t.z - 1.5, r > 0.8 ? .rose : .gold, 0.05, turn: r * 7, shine: 0.6)
            }
        }
    }

    /// Spreads the light of all bulbs: a tight glow around each one, and a wide haze where there are many.
    private mutating func shine() {
        let w = p.w, h = p.h
        func blurred(_ r: Int, _ gain: Float) -> [Float] {
            var a = [Float](repeating: 0, count: w * h)
            for b in bulbs where b.x >= 0 && b.x < w && b.y >= 0 && b.y < h { a[min(h - 1, b.y + b.size / 2) * w + min(w - 1, b.x + b.size / 2)] += Float(Double(b.size * b.size) * b.shine) * gain }
            for _ in 0..<2 { for across in [true, false] {
                var out = a
                let n = across ? w : h, step = across ? 1 : w
                for line in 0..<(across ? h : w) {
                    let start = across ? line * w : line
                    var sum: Float = 0
                    for i in -r..<n {
                        if i + r < n { sum += a[start + (i + r) * step] }
                        if i - r - 1 >= 0 { sum -= a[start + (i - r - 1) * step] }
                        if i >= 0 { out[start + i * step] = max(0, sum) / Float(2 * r + 1) }
                    }
                }
                a = out
            } }
            return a
        }
        let u = max(1, Int(unit.rounded())), near = blurred(3 * u, 3.2), wide = blurred(18 * u, 3.4)
        for y in 0..<h { for x in 0..<w { // and the glow of the busy street below
            let i = y * w + x, u = (Double(x) - W / 2) / H, street = 0.50 * exp(-Double(y) / H / 0.13) * exp(-u * u / 0.35)
            glow[i] = min(1, min(1, near[i]) * 0.55 + min(1, wide[i]) * 0.60 + Float(street))
        } }
    }
    private func warmth(_ x: Int, _ y: Int) -> Double { x >= 0 && x < p.w && y >= 0 && y < p.h ? Double(glow[y * p.w + x]) : 0 }
    private static let either = Shades(0, 1)

    // MARK: The sky

    private mutating func paintSky() {
        for y in 0..<p.h { for x in 0..<p.w {
            let dx = Double(x) - moonAt.x, dy = Double(y) - moonAt.y, far = hypot(dx, dy) / moonAt.r, v = Double(y) / H
            let halo = far < 1 ? 1 : exp(-(far - 1) * 0.85)
            let light = 0.10 + 0.52 * halo + 0.20 * (1 - v)
            let g = warmth(x, y)
            // Warm light wins close to the bulbs. The two colors are mixed pixel by pixel.
            if Lights.either.at(min(1, g * 5 - 0.9), x + 1, y + 2) == 1 { p[x, y] = Lights.warm.at(0.10 + g * 0.95, x, y); continue }
            p[x, y] = Lights.sky.at(light, x, y)
            // Thin clouds, lit from the side of the moon.
            let u = Double(x) / H, wv = v + 0.05 * sin(u * 2.2 + 1)
            func body(_ v: Double) -> Double { rough(u * 1.7 + 0.5 * noise(u * 4, v * 8, 13), v * 7.5, 17) - 0.55 - 0.10 * abs(v - 0.62) - 0.16 * smooth(0.80, 1, v) }
            let thick = body(wv)
            if thick > 0, thick * 24 > 0.4 + Double((x ^ y) & 1) * 0.5 {
                let toward = dy > 0 ? -0.03 : 0.03
                p[x, y] = Lights.cloud.at(0.10 + 0.62 * halo + (thick - body(wv + toward)) * 3.2 + 0.25 * (rough(u * 6, v * 28, 19) - 0.5), x, y)
            }
        } }
        for n in 0..<70 { // stars, only where the moon leaves the sky dark
            let x = Int(noise(Double(n) * 1.7, 1, 23) * W), y = Int(H * (0.35 + 0.65 * noise(Double(n) * 2.3, 2, 23)))
            if hypot(Double(x) - moonAt.x, Double(y) - moonAt.y) > moonAt.r * 2.1, warmth(x, y) < 0.08 { p[x, y] = Lights.sky.at(noise(Double(n), 3, 23) > 0.7 ? 1 : 0.72, 0, 0) }
        }
    }

    /// The full moon with its real seas, as seen from the northern half of the Earth.
    private mutating func paintMoon() {
        let seas: [(Double, Double, Double, Double)] = [(-0.28, 0.50, 0.30, 0.25), (0.26, 0.43, 0.18, 0.17), (0.40, 0.14, 0.24, 0.18), (0.76, 0.29, 0.09, 0.11), (0.68, -0.08, 0.13, 0.20), (0.49, -0.27, 0.10, 0.10),
                                                        (-0.64, 0.16, 0.22, 0.42), (-0.60, -0.40, 0.12, 0.12), (-0.24, -0.34, 0.25, 0.17), (0.02, 0.82, 0.40, 0.05), (-0.30, 0.02, 0.24, 0.16)]
        let r = moonAt.r
        for y in max(0, Int(moonAt.y - r))...min(p.h - 1, Int(moonAt.y + r) + 1) { for x in max(0, Int(moonAt.x - r))...min(p.w - 1, Int(moonAt.x + r) + 1) {
            let a = (Double(x) + 0.5 - moonAt.x) / r, b = (Double(y) + 0.5 - moonAt.y) / r, d = hypot(a, b)
            if d > 1 { continue }
            let u = a + 0.30 * (rough(a * 3.4 + 9, b * 3.4 + 9, 31) - 0.5), v = b + 0.30 * (rough(a * 3.4 + 30, b * 3.4 + 5, 37) - 0.5)
            let sea = seas.map { s in smooth(1.45, 0.55, hypot((u - s.0) / s.2, (v - s.1) / s.3)) }.max()!
            var t = 0.90 - 0.52 * sea * (0.8 + 0.4 * noise(a * 7, b * 7, 33)) - 0.16 * pow(d, 5) + 0.16 * (rough(a * 9, b * 9, 35) - 0.5)
            let ray = (x: a + 0.14, y: b + 0.68), far = hypot(ray.x, ray.y) // the young crater with its rays
            t += far < 0.045 ? -0.12 : 0.22 * exp(-far * 5) + 0.12 * exp(-far * 2.2) * max(0, cos(atan2(ray.y, ray.x) * 9) - 0.5)
            p[x, y] = Lights.moon.at(t, x, y)
        } }
    }

    // MARK: Trees, wires and bulbs, the far ones first

    private static let trees: [(x: Double, z: Double, wide: Double, n: Int)] = [
        (-10.4, 60, 3.6, 1), (10.6, 54, 3.8, 2), (-10.6, 38, 3.8, 3), (10.8, 33, 3.6, 4), (-11, 23, 4.0, 5), (11.4, 19, 4.0, 6), (-11.8, 11.5, 4.0, 7), (12.6, 9, 4.2, 8), (-22, 16, 5.5, 9), (24, 14, 5.5, 10), (-34, 20, 7, 11), (36, 18, 7, 12)]

    private mutating func paintStreet() {
        var things: [(d: Double, draw: (inout Lights) -> Void)] = []
        for t in Lights.trees { things.append((spot(t.x, 9, t.z).d, { $0.tree(t) })) }
        for g in Lights.garlands { things.append((spot(0, 9, g.z).d + 0.4, { $0.wire(g) })) }
        for b in bulbs { things.append((b.d, { $0.light(b) })) }
        for t in things.sorted(by: { $0.d > $1.d }) { t.draw(&self) }
        owl()
        frame()
    }

    /// The small thing to find: a white owl on a wire, next to the moon.
    private mutating func owl() {
        let g = Lights.garlands[0], k = max(1, Int(unit.rounded()))
        let edge = (Lights.stand.x - (W / 2 - Double(12 * k)) * spot(0, drop(g, 0), g.z).d / f) / 10.5 // on an upright screen it moves in
        let u = max(-0.33, edge), q = spot(u * 10.5, drop(g, u), Lights.along(g, u))
        let bird = ["....#########....", "..#############..", ".###############.", ".###############.", "####+++###+++####", "###+ooo+#+ooo+###", "###+oeo+#+oeo+###", "###+ooo+e+ooo+###",
                    "####+++#e#+++####", ".###############.", ".###############.", "..#############..", ".##+####+####+##.", "+###+##+#+##+###+", "+##+##+###+##+##+", "++####+###+####++",
                    "++##+###+###+##++", "++###+#####+###++", "+++###+###+###+++", ".++####+#+####++.", ".+++#########+++.", "..+++#######+++..", ".....#######.....", ".....oo...oo....."]
        let foot = Int(q.y) + max(1, Int(0.10 * f / q.d + 0.5))
        for (row, line) in bird.enumerated() { for (col, c) in line.enumerated() where c != "." {
            let color = c == "e" ? Lights.dark.at(0, 0, 0) : c == "o" ? Lights.lit.at(1, 0, 0) : Lights.moon.at(c == "+" ? 0 : 0.5 + Double(col) * 0.03, col, row)
            for j in 0..<k { for i in 0..<k { p[Int(q.x) + (col - 8) * k + i, foot + (23 - row) * k + j] = color } }
        } }
    }

    private mutating func wire(_ g: Garland) {
        let steps = Int(max(W, H) * 5)
        for i in 0...steps {
            let u = (Double(i) / Double(steps) * 2 - 1) * 3, q = spot(u * 10.5, drop(g, u), Lights.along(g, u)), y = Int(q.y) + max(1, Int(0.10 * f / q.d + 0.5))
            p[Int(q.x), y] = Lights.dark.at(0.8, 0, 0)
        }
    }

    private mutating func light(_ b: Bulb) {
        for j in 0..<b.size { for i in 0..<b.size {
            if b.size > 2, i == 0 || i == b.size - 1, j == 0 || j == b.size - 1 { continue } // round corners
            // One above the first of its three shades, so it breathes one step down and one up.
            p.cycle(b.x + i, b.y + j, (Double(b.tint.rawValue) * 3 + 1.001) / Double(Lights.bulbs.colors.count - 1), Lights.bulbs, turn: b.turn)
        } }
    }

    private mutating func leaf(_ x: Int, _ y: Int, _ t: Double) {
        guard x >= 0, x < p.w, y >= 0, y < p.h else { return }
        let g = warmth(x, y)
        p[x, y] = Lights.either.at(min(1, g * 2.6 - 0.65), x + 1, y + 2) == 1 && t > 0.14 ? Lights.lit.at(t * 0.7 + g * 0.5, x, y) : Lights.leaves.at(t, x, y)
    }

    /// A round crown of tufts on a trunk. The moon lights the side that faces it.
    private mutating func tree(_ t: (x: Double, z: Double, wide: Double, n: Int)) {
        let foot = spot(t.x, 0.5, t.z), neck = spot(t.x, 8, t.z), top = spot(t.x, 9.8, t.z), s = f / top.d, wide = t.wide * s
        let steps = max(1, Int(neck.y - foot.y))
        for j in 0...steps { let k = Double(j) / Double(steps), x = foot.x + (neck.x - foot.x) * k, half = max(1, 0.34 * f / (foot.d + (neck.d - foot.d) * k))
            for i in Int(-half)...Int(half) { leaf(Int(x) + i, Int(foot.y) + j, 0.22 + 0.10 * noise(Double(i), Double(j) / 5, 41)) } }
        let mx = moonAt.x - top.x, my = moonAt.y - top.y, m = max(1, hypot(mx, my)), count = 44
        var tufts = (0..<count).map { i -> (x: Double, y: Double, r: Double) in
            let a = Double(i) * 2.399, k = sqrt((Double(i) + 0.5) / Double(count))
            return (cos(a) * k * (0.86 + 0.25 * noise(Double(i), Double(t.n), 47)), sin(a) * k * (0.52 + 0.22 * noise(Double(i), Double(t.n), 49)), 0.17 + 0.15 * noise(Double(i), Double(t.n), 43))
        }
        func facing(_ x: Double, _ y: Double) -> Double { (x * mx + y * my) / m }
        tufts.sort { facing($0.x, $0.y) < facing($1.x, $1.y) }
        for c in tufts {
            let cx = top.x + c.x * wide, cy = top.y + c.y * wide, r = max(1, c.r * wide)
            for j in Int(-r - 1)...Int(r + 1) { for i in Int(-r - 1)...Int(r + 1) {
                let u = Double(i) / r, v = Double(j) / r, px = Int(cx) + i, py = Int(cy) + j
                let speck = noise(Double(px) * 0.75, Double(py) * 0.75, 45) - 0.5
                if u * u + v * v > 1 + speck * 0.7 { continue }
                leaf(px, py, 0.27 + 0.20 * facing(u, v) + 0.26 * facing(c.x, c.y) + 0.34 * speck)
            } }
        }
    }

    /// Dark leaves close to you along the bottom, higher at both sides.
    private mutating func frame() {
        for x in 0..<p.w {
            let u = (Double(x) - W / 2) / H, edge = H * (0.050 + 0.085 * min(1.6, pow(abs(u) * 1.25, 2.4))) + 10 * unit * rough(Double(x) / (14 * unit), 1, 71)
            for y in 0..<max(0, min(p.h, Int(edge))) {
                let down = (edge - Double(y)) / (24 * unit)
                p[x, y] = Lights.dark.at(0.85 - 0.75 * down + 0.5 * (rough(Double(x) / (6 * unit), Double(y) / (5 * unit), 73) - 0.5), x, y)
            }
        }
    }
}
