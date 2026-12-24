import AppKit

/// The Thar desert at noon, seen from the shade of a palace window.
let rajasthanNoon = Theme(
    id: "rajasthan-noon", name: "Rajasthan Noon", icon: "sun.max",
    mood: "Hot sand drifts past a fort and three camels",
    ground: rgb(30, 18, 24),
    ink: rgb(230, 180, 105),
    animation: { Cycle(Desert($0.size).base, Desert.sand) },
    mascot: nil,
    bar: stubbornCamel,
    vivid: true)

/// Dunes, a sandstone fort and a caravan under a white sun. Only the sand on the nearest dune moves.
private struct Desert {
    static let sky = Shades(0xfffef2, 0xfbf5dc, 0xeeefd9, 0xd8e8dc, 0xb8dcdf, 0x94cbdc, 0x71b6d4, 0x539ec8, 0x3b85b6, 0x2a6c9e, 0x1f5685)
    static let sand = Shades(0xfff4d2, 0xfce2aa, 0xf4cb82, 0xe7b264, 0xd4984f, 0xba7e47, 0x9b684c, 0x7c5657, 0x5f4860, 0x47395d)
    static let far = Shades(0xf8ecd0, 0xf0dcb4, 0xe5c99b, 0xd3b18c, 0xb99c8e, 0x9d8a97)
    static let stone = Shades(0xffeebb, 0xf8d692, 0xe9ba72, 0xcf995d, 0xab7859, 0x865f61, 0x634b62)
    static let fur = Shades(0xe9bd83, 0xc99458, 0xa06f42, 0x74503a, 0x4e3839)
    static let cloth = [Shades(0xe2483d, 0xa52a3a), Shades(0xf7b733, 0xc98324), Shades(0x2e9c98, 0x1c6470), Shades(0xfaf3e2, 0xcdbfb4)]
    static let dark = Shades(0x140b12, 0x20121a, 0x2f1b22, 0x43282a, 0x5e3a33, 0x84553f, 0xbd8250)
    static let bird = Shades(0x0f3f66, 0x1767a0, 0x1f97b8, 0x3fc0a5)

    private(set) var base: Pixels
    private var w: Int { base.w }
    private var h: Int { base.h }
    private let W: Double, H: Double, horizon: Double, unit: Double // `unit` is one pixel on a MacBook

    init(_ size: CGSize) {
        base = Pixels(size)
        W = Double(base.w)
        H = Double(base.h)
        unit = H / 369
        horizon = 0.42 * H
        drawSky()
        dune([(-0.1, 0.045), (0.12, 0.075), (0.46, 0.05), (0.66, 0.095), (0.93, 0.065), (1.2, 0.1)], at: 0.40, Desert.far, 3)
        fort(0.335 * W, 0.415 * H)
        dune([(-0.15, 0.03), (0.17, 0.075), (0.52, 0.045), (0.80, 0.115), (1.15, 0.05)], at: 0.345, Desert.far, 5)
        let ridge = [(-0.2, 0.10), (0.06, 0.13), (0.40, 0.055), (0.74, 0.145), (1.12, 0.09)]
        dune(ridge, at: 0.235, Desert.sand, 7)
        caravan(on: ridge)
        dune([(-0.25, 0.05), (0.30, 0.155), (0.93, 0.075), (1.3, 0.16)], at: 0.115, Desert.sand, 9, moves: true)
        drawWindow()
    }

    private mutating func drawSky() {
        let sun = (x: 0.735 * W, y: 0.775 * H)
        for y in 0..<h { for x in 0..<w {
            let up = (Double(y) - horizon) / (H - horizon), away = hypot(Double(x) - sun.x, Double(y) - sun.y) / H
            let glare = 0.75 * exp(-pow(away / 0.12, 1.2)) + 0.25 * exp(-away / 0.4)
            base[x, y] = away < 0.043 ? Desert.sky.colors[0] : Desert.sky.at(0.16 + 0.80 * pow(max(0, up), 0.75) - 0.75 * glare, x, y)
        } }
    }

    /// Height of a row of dunes between summits given as (across, height).
    private func crest(_ summits: [(Double, Double)], _ foot: Double, _ seed: Int, _ x: Double) -> Double {
        let u = x / W, i = max(1, summits.firstIndex { $0.0 > u } ?? summits.count - 1), a = summits[i - 1], b = summits[i], t = (u - a.0) / (b.0 - a.0)
        return H * (foot + a.1 + (b.1 - a.1) * t - 0.37 * (b.0 - a.0) * t * (1 - t)) + 1.5 * unit * noise(x / (30 * unit), 1, seed)
    }

    /// Wind builds each dune with a long lit back and a steep face in shadow, and the line between them winds down towards you.
    private mutating func dune(_ summits: [(Double, Double)], at foot: Double, _ list: Shades, _ seed: Int, moves: Bool = false) {
        /// How far the winding edge of summit `s` has moved sideways at a depth below the crest.
        func edge(_ s: (Double, Double), _ down: Double) -> Double {
            s.0 * W - H * (0.62 * down + 0.055 * sin(down * 21 + Double(seed)) * min(1, down * 12))
        }
        for x in 0..<w {
            let px = Double(x), crest = crest(summits, foot, seed, px)
            for y in 0..<max(0, min(h, Int(crest))) {
                let py = Double(y), down = (crest - py) / H, i = summits.firstIndex { edge($0, max(0, H * (foot + $0.1) - py) / H) > px } ?? summits.count
                let ahead = i < summits.count ? edge(summits[i], max(0, H * (foot + summits[i].1) - py) / H) - px : W
                let behind = i > 0 ? px - edge(summits[i - 1], max(0, H * (foot + summits[i - 1].1) - py) / H) : W
                // To the right of an edge the sun is on the sand, to the left the slope falls into shadow.
                let reach = H * (0.05 + 0.55 * down), shade = ahead < reach ? 0.62 - 0.24 * ahead / reach : 0
                let grain = rough(px / (34 * unit), py / (9 * unit), seed + 2) - 0.5
                var tone = shade > 0 ? shade + 0.08 * grain : 0.10 + 0.22 * min(1, behind / (0.75 * H)) + 0.5 * down + 0.14 * grain
                if down < 0.006, shade == 0 { tone = 0 } // the sun catches the crest
                if moves {
                    let z = 1 / (0.36 - py / H), wave = (py / H * z * 7 + 0.9 * noise(px / (60 * unit), py / (16 * unit), 21)) * 2.6 + px / H * 1.3
                    tone += 0.085 * sin(wave * 2 * .pi) * min(1, down * 14) * (shade > 0 ? 0.6 : 1)
                    base.cycle(x, y, tone, list, turn: wave)
                } else { base[x, y] = list.at(tone, x, y) }
            }
        }
    }

    private mutating func box(_ x: Double, _ y: Double, _ wide: Double, _ tall: Double, _ s: Shades, _ light: (Double, Double) -> Double) {
        for j in 0..<max(1, Int(tall)) { for i in 0..<max(1, Int(wide)) {
            let px = Int(x) + i, py = Int(y) + j
            base[px, py] = s.at(light(Double(i) / wide, Double(j) / tall), px, py)
        } }
    }

    /// A round tower or bastion, lit from the right, with battlements.
    private mutating func tower(_ x: Double, _ y: Double, _ half: Double, _ tall: Double, _ step: Double) {
        for j in 0..<Int(tall) {
            let v = Double(j) / tall, r = half * (1.10 - 0.10 * v)
            if j >= Int(tall - step) { // battlements
                for i in Int(-half)...Int(half) where (i + 100) / max(1, Int(step * 0.8)) % 2 == 0 { base[Int(x) + i, Int(y) + j] = Desert.stone.at(0.40 - 0.34 * Double(i) / half, Int(x) + i, Int(y) + j) }
                continue
            }
            for i in Int(-r)...Int(r) {
                let band = abs(v - 0.80) < 0.6 / tall * step ? 0.22 : 0, grain = noise(Double(i) * 0.6 + x, Double(j) * 1.3, 31) - 0.5
                base[Int(x) + i, Int(y) + j] = Desert.stone.at(0.42 - 0.42 * Double(i) / r + band + 0.16 * grain + 0.10 * (1 - v), Int(x) + i, Int(y) + j)
            }
        }
    }

    /// A small open pavilion with a dome, as on every Rajput palace.
    private mutating func pavilion(_ x: Double, _ y: Double, _ s: Double) {
        box(x - 3 * s, y, 6 * s, s, Desert.stone) { u, _ in 0.45 - 0.35 * u }
        for p in [-2.6, -0.4, 1.8] { box(x + p * s, y + s, max(1, 0.8 * s), 2.6 * s, Desert.stone) { _, _ in p > 0 ? 0.1 : 0.55 } }
        box(x - 3.5 * s, y + 3.5 * s, 7 * s, max(1, 0.8 * s), Desert.stone) { u, _ in 0.35 - 0.35 * u }
        for j in 0..<Int(3.2 * s) {
            let half = 2.8 * s * sqrt(max(0, 1 - pow(Double(j) / (3.2 * s), 2)))
            for i in Int(-half)...Int(half) { base[Int(x) + i, Int(y + 4.2 * s) + j] = Desert.stone.at(0.42 - 0.46 * Double(i) / (2.8 * s), Int(x) + i, j) }
        }
        box(x, y + 7.2 * s, 1, 1.6 * s, Desert.stone) { _, _ in 0.6 }
    }

    /// The fort on its rock, with a red flag on the highest roof.
    private mutating func fort(_ x: Double, _ y: Double) {
        let s = 1.5 * unit, half = 74 * s, rise = 17 * s
        func hill(_ px: Double) -> Double { // a flat-topped rock with worn sides
            let k = min(1, max(0, (half * 1.32 - abs(px - x)) / (half * 0.42)))
            return y - 12 * s + (rise + 12 * s) * k * k * (3 - 2 * k) * (0.95 + 0.1 * noise(px / (9 * unit), 1, 33))
        }
        for px in Int(x - half * 1.35)...Int(x + half * 1.35) where px >= 0 && px < w {
            let t = hill(Double(px))
            for py in Int(y - 12 * s)..<max(Int(y - 12 * s), Int(t)) {
                let rib = rough(Double(px) / (5 * unit), Double(py) / (12 * unit), 35) - 0.5
                base[px, py] = Desert.stone.at(0.40 - 0.16 * (Double(px) - x) / half + 0.85 * rib, px, py)
            }
        }
        let floor = y + rise
        // The palace behind the walls: blocks with rows of small windows, higher towards the middle.
        for (bx, wide, tall) in [(-46.0, 26.0, 27.0), (-22, 20, 35), (22, 24, 31), (-4, 28, 43), (44, 18, 25)] {
            box(x + bx * s - wide * s / 2, floor, wide * s, tall * s, Desert.stone) { u, v in
                let col = (u * wide / 4).truncatingRemainder(dividingBy: 1), row = (v * tall / 7).truncatingRemainder(dividingBy: 1)
                if v > 0.97 { return 0.05 }
                if col > 0.3, col < 0.62, row > 0.35, row < 0.75 { return 0.95 } // windows
                return (row < 0.14 ? 0.42 : 0.16) + (u < 0.12 ? 0.35 : 0) - 0.12 * u
            }
        }
        for (px, py, size) in [(-54.0, 27.0, 1.1), (-38, 27, 1.1), (-27, 35, 1.2), (-12, 43, 1.25), (4, 43, 1.7), (15, 31, 1.1), (30, 31, 1.2), (45, 25, 1.3)] { pavilion(x + px * s, floor + py * s, size * s) }
        // The walls: a ring of round bastions, bigger at the corners.
        box(x - 70 * s, floor - 5 * s, 140 * s, 16 * s, Desert.stone) { u, v in 0.44 - 0.2 * u + (v > 0.85 ? -0.2 : 0) }
        for k in 0..<13 {
            let u = Double(k) / 12 * 2 - 1, big = k % 4 == 0 ? 1.25 : 1.0
            tower(x + u * 70 * s, floor - 8 * s - 2 * s * (1 - u * u), 5.6 * s * big, 21 * s * big, 1.8 * s)
        }
        // The gate, and the flag.
        box(x + 8 * s, floor - 9 * s, 7 * s, 9 * s, Desert.stone) { u, v in abs(u - 0.5) * 2 < sqrt(max(0, 1 - v * v)) ? 1 : 0.3 }
        box(x + 4 * s, floor + 57 * s, 1, 11 * s, Desert.stone) { _, _ in 0.9 }
        for i in 0..<Int(9 * s) { box(x + 4 * s + 1 + Double(i), floor + (64 - 0.7 * sin(Double(i) / s * 0.9)) * s + Double(i) * 0.12, 1, max(1, (4 - 0.36 * Double(i) / s) * s), Desert.cloth[0]) { _, v in v < 0.4 ? 1 : 0 } }
    }

    /// `o` is fur, `d` the legs on the far side, `1` to `4` cloth, `b` and `g` feathers, `k` dark, `s` skin.
    private mutating func stamp(_ rows: [String], _ x: Double, _ y: Double, _ swap: Int = 0) {
        let zoom = max(1, Int(unit.rounded()))
        for (line, row) in rows.reversed().enumerated() { for (i, c) in row.enumerated() where c != "." {
            for a in 0..<zoom { for b in 0..<zoom {
                let px = Int(x) + i * zoom + a, py = Int(y) + line * zoom + b, up = Double(line) / Double(rows.count)
                switch c {
                case "o": base[px, py] = Desert.fur.at(0.62 - 0.62 * up + (line > 0 && rows[rows.count - line].dropFirst(i).first == "." ? 0.25 : 0), px, py)
                case "d": base[px, py] = Desert.fur.at(0.85, px, py)
                case "k": base[px, py] = Desert.fur.colors[4]
                case "b", "g": base[px, py] = Desert.bird.at((c == "g" ? 0.75 : 0.40) - 0.3 * Double(i % 3) / 3, px, py)
                case "s": base[px, py] = Desert.fur.colors[3]
                default: base[px, py] = Desert.cloth[(Int(String(c))! - 1 + swap) % 4].colors[i % 5 == 4 ? 1 : 0]
                }
            } }
        } }
    }

    private static let camel = [
        "....oo..............................",
        "..ooooo.............................",
        ".oookooo............................",
        "ooooooooo...........................",
        ".oo..oooo...........................",
        "......ooo...........ooo.............",
        "......ooo..........11111............",
        "......111.........o22222o...........",
        "......oooo.......oo11111oo..........",
        ".......ooo......ooo11111ooo.........",
        ".......oooo...ooooo11111oooooo......",
        ".......oooooooooooo22222ooooooooo...",
        "........ooooooooooo11111oooooooooo..",
        ".........oooooooooo11111ooooooooooo.",
        "..........oooooooooo222oooooooooo.o.",
        "...........ooooooooo.2.ooooooooo..o.",
        "...........oooooooooooooooooooo...k.",
        "...........ooood.ooooooo..doooo.....",
        "...........ooo.dd.........ddoooo....",
        "...........ooo.dd.........dd.ooo....",
        "...........ooo..dd........dd..ooo...",
        "............oo..dd.........dd.ooo...",
        "............oo...dd........dd..oo...",
        "............oo...dd.........dd.oo...",
        "............oo...dd.........dd.oo...",
        "...........oo.....dd.......dd..oo...",
        "...........oo.....dd.......dd...oo..",
        "...........oo......dd......dd...oo..",
        "..........ooo.....ddd.....ddd..ooo.."]
    private static let peacock = [
        ".g.g.g.......................",
        "..ggg........................",
        "...b.........................",
        "..bbb........................",
        "33bkb........................",
        "...bb........................",
        "...bb........................",
        "...bbb.......................",
        "...bbbb......................",
        "....bbbbbb...................",
        "....bbbbbbbgg................",
        ".....bbbbbbggggg.............",
        "......bbbbbggg2ggggg.........",
        ".......bbbbgggggg2ggggg......",
        ".........k..ggg2ggggg2ggggg..",
        ".........k......ggggggggg2ggg",
        "........kk..........ggg2gggg."]
    private static let guide = [
        "..111..", ".11111.", ".1111..", "..sss..", "..ss...", ".4444..", "444444.", "444444.", "s44444s", ".44444.", ".44444.", ".44444.", ".44.44.", ".44.44.", ".s...s.", ".k...kk"]

    /// Three camels and their guide walk along the crest. At noon their shadows lie right below them.
    private mutating func caravan(on ridge: [(Double, Double)]) {
        let zoom = Double(max(1, Int(unit.rounded())))
        func put(_ rows: [String], _ x: Double, _ swap: Int) {
            let wide = Double(rows[0].count) * zoom, y = min(crest(ridge, 0.235, 7, x + wide * 0.35), crest(ridge, 0.235, 7, x + wide * 0.85)) - zoom
            for j in 0..<Int(4 * zoom) { for i in 0..<Int(wide) {
                let k = abs(Double(i) / wide - 0.5) * 2 + Double(j) / (5 * zoom), px = Int(x) + i, py = Int(y) - j
                if k < 0.95 { base[px, py] = Desert.sand.at(0.66 - 0.2 * k, px, py) }
            } }
            stamp(rows, x, y, swap)
        }
        let step = max(0.085 * W, 39 * zoom), last = 0.785 * W // on a narrow screen they still walk one behind the other
        for n in 0..<3 { put(Desert.camel, last - Double(2 - n) * step, n) }
        put(Desert.guide, last - 2 * step - 13 * zoom, 0)
    }

    /// The window you look through: a scalloped arch of dark stone with sun on its inner edge, and a peacock on the sill.
    private mutating func drawWindow() {
        let middle = W / 2, half = 0.452 * W, spring = 0.70 * H, rise = 0.235 * H, sill = 0.072 * H
        func opening(_ x: Double) -> Double { // height of the arch at x
            let u = min(1, abs(x - middle) / half), foil = abs(sin(.pi * 5.5 * pow(u, 1.25) + .pi / 2))
            return u >= 1 ? 0 : spring + rise * pow(1 - pow(u, 2.1), 0.75) + 0.028 * H * foil * (1 - 0.5 * u)
        }
        for x in 0..<w {
            let px = Double(x), roof = opening(px), side = half - abs(px - middle)
            for y in 0..<h {
                let py = Double(y), inside = side > 0 && py < roof && py > sill
                if inside { continue }
                // Distance to the opening, for the lit edge and the carved lines that follow it.
                let out = py <= sill ? sill - py : side <= 0 ? (py < spring ? -side : hypot(-side, 0)) : py - roof
                let line = Int(out / unit), lit = px < middle && py < spring || py <= sill
                var tone = 0.12 + 0.10 * (noise(px / (5 * unit), py / (5 * unit), 41) - 0.5)
                if line < 2 { tone = lit ? 0.98 - 0.12 * Double(line) : 0.62 } else if line == 6 || line == 7 { tone = 0.46 } else if line > 7, line < 20, py > sill {
                    let a = (px + py) / (12 * unit), b = (px - py) / (12 * unit) // a carved lattice
                    if min(abs(a - a.rounded()), abs(b - b.rounded())) < 0.10 { tone = 0.36 }
                } else if line == 20 { tone = 0.40 }
                base[x, y] = Desert.dark.at(tone, x, y)
            }
        }
        stamp(Desert.peacock, 0.135 * W, sill + 1)
    }
}
