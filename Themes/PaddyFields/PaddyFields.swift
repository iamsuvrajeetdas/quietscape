import AppKit

let paddyFields = Theme(
    id: "paddy-fields", name: "Paddy Fields Vivid", icon: "square.grid.2x2",
    mood: "Wind over the rice, and one small tiger",
    ground: rgb(38, 76, 47),
    rim: [0x5fb85a, 0xb4dc60, 0xe6cf5a, 0x8cc860, 0x3fa080],
    animation: { Cycle(Paddies($0).p) },
    bar: tigerInTheRice)

/// Rice fields from straight above, about 40 stories up. Only the wind in the rice moves.
/// Places are metres on the ground, or pixels from the middle of the picture with y pointing down.
private struct Paddies {
    static let crops = [Shades(0x16301f, 0x1d3d27, 0x264c2f, 0x316238, 0x40703f, 0x517f49),  // deep green
                        Shades(0x253f1f, 0x305027, 0x3f632f, 0x507638, 0x658a44, 0x7d9d53),  // fresh green
                        Shades(0x3f4a20, 0x525e28, 0x687331, 0x80893b, 0x989e49, 0xaeb15c),  // turning
                        Shades(0x5c4419, 0x725621, 0x8c6b2a, 0xa28037, 0xba9747, 0xcdac5a),  // gold
                        Shades(0x4d3a1d, 0x634a25, 0x7b5d2e, 0x947239, 0xab8848, 0xbf9d5b)]  // old gold
    static let earth = Shades(0x2a2118, 0x3b2e20, 0x4e3d2a, 0x635037, 0x7a6547)
    static let water = Shades(0x1d3034, 0x294349, 0x3b5b61, 0x5a7f84, 0x8db0b0, 0xd2e2d8)
    static let metre = 0.26, canal = -27.0 // metres in one pixel, and where the channel across the picture runs

    struct Column { let id: Int, left: Double, water: Bool, rows: [Double], before: Int; var half: Double { water ? 0.8 : 0.36 } }
    struct Spot { var ground: Shades?, crop = 0, own = 0.0, edge = 0.0, shade = 9.0 } // `ground` is nil on rice, `edge` is the way to the next dike

    var p: Pixels
    var columns: [Column] = []
    var home = (0, 0) // the field of the tiger, always deep green

    /// Fixed numbers that decide the size and the crop of each field.
    static func pick(_ a: Int, _ b: Int, _ seed: Int) -> Double {
        var n = UInt64(bitPattern: Int64(a &* 374_761_393 &+ b &* 668_265_263 &+ seed &* 1_274_126_177))
        n = (n ^ (n >> 13)) &* 1_274_126_177
        return Double((n ^ (n >> 16)) & 0xFFFF) / 65535
    }

    init(_ size: CGSize) {
        p = Pixels(size)
        let far = Double(p.w + p.h) * Paddies.metre / 2 + 70
        func column(_ id: Int, _ left: Double) -> Column {
            var rows: [Double] = [], y = -130 + 9 * Paddies.pick(id, 2, 6), k = 0
            while y < far { if abs(y - Paddies.canal) > 10 { rows.append(y) }; y += 23 + 17 * Paddies.pick(id, k, 7); k += 1 }
            y = -130; k = -1
            while y > -far { y -= 23 + 17 * Paddies.pick(id, k, 7); rows.insert(y, at: 0); k -= 1 }
            return Column(id: id, left: left, water: (id % 3 + 3) % 3 == 1, rows: rows, before: -1 - k)
        }
        func width(_ id: Int) -> Double { 38 + 20 * Paddies.pick(id, 1, 5) }
        var x = -150.0, id = 0
        while x < far { columns.append(column(id, x)); x += width(id); id += 1 }
        x = -150; id = -1
        while x > -far { x -= width(id); columns.insert(column(id, x), at: 0); id -= 1 }
        let middle = field(land(0, 0))
        home = (middle.column, middle.row)
        paint()
    }

    /// From the picture to the land, which is turned a little and has no ruler-straight edges.
    private func land(_ x: Double, _ y: Double) -> (Double, Double) {
        let a = 0.13, X = x * Paddies.metre, Y = -y * Paddies.metre, u = X * cos(a) + Y * sin(a), v = Y * cos(a) - X * sin(a)
        func bend(_ s: Double, _ n: Int) -> Double { 1.8 * (noise(u / 34 + s, v / 34 + 9, n) - 0.5) + 0.35 * (noise(u / 3 + s, v / 3, n + 1) - 0.5) }
        return (u + bend(9, 1), v + bend(40, 3))
    }

    private func field(_ at: (Double, Double)) -> (column: Int, row: Int) {
        let c = max(0, (columns.firstIndex { $0.left > at.0 } ?? columns.count) - 1), rows = columns[c].rows
        return (c, max(0, (rows.firstIndex { $0 > at.1 } ?? rows.count) - 1))
    }

    private func spot(_ u: Double, _ v: Double) -> Spot {
        let (c, r) = field((u, v)), a = columns[c], b = columns[min(c + 1, columns.count - 1)]
        let left = u - a.left - a.half, right = b.left - b.half - u, bank = abs(v - Paddies.canal) - 0.9
        if bank < 0 || (left < 0 && a.water) || (right < 0 && b.water) {
            return Spot(ground: Paddies.water, edge: max(-bank, max(a.water ? -left : -9, b.water ? -right : -9)))
        }
        let l = left - (a.water ? 0.55 : 0), low = v - a.rows[r] - 0.34, high = (r + 1 < a.rows.count ? a.rows[r + 1] : 9_999) - 0.34 - v
        let d = min(l, right - (b.water ? 0.55 : 0), low, high, bank - 0.55)
        if d < 0 { return Spot(ground: Paddies.earth, edge: -d) }
        let n = r - a.before, k = Paddies.pick(a.id * 7 + 3, n * 5 + 1, 31) // `n` is the same on every screen
        let crop = (c, r) == home ? 0 : k < 0.26 ? 0 : k < 0.50 ? 1 : k < 0.62 ? 2 : k < 0.86 ? 3 : 4
        return Spot(crop: crop, own: Paddies.pick(a.id, n, 51), edge: d, shade: min(l, high, v < Paddies.canal ? bank - 0.55 : 9))
    }

    /// Where the tiger was `t` pixels ago. It came from the lower left.
    private static func path(_ t: Double) -> (Double, Double) { (-t * 0.86 + 9 * sin(t / 31) + 3 * sin(t / 11 + 1), t * 0.50 + 10 * sin(t / 43)) }

    private mutating func paint() {
        let w = p.w, h = p.h, midX = w / 2, midY = h / 2, tiger = Paddies.tiger()
        var trail = [Double](repeating: 9, count: w * h), age = trail // the way to the trail, and how old it is there
        for t in stride(from: 0.0, to: Double(w) * 0.62, by: 0.5) {
            let q = Paddies.path(t), x = midX + Int(q.0.rounded(.down)), y = midY + Int(q.1.rounded(.down))
            for j in y - 4...y + 4 where j >= 0 && j < h { for i in x - 4...x + 4 where i >= 0 && i < w {
                let d = hypot(Double(i - midX) + 0.5 - q.0, Double(j - midY) + 0.5 - q.1)
                if d < trail[j * w + i] { trail[j * w + i] = d; age[j * w + i] = t }
            } }
        }
        for j in 0..<h { for x in 0..<w {
            let y = h - 1 - j // rows of the picture count from the bottom
            if let c = tiger[[x - midX, j - midY]] { p[x, y] = c; continue }
            let (u, v) = land(Double(x - midX) + 0.5, Double(j - midY) + 0.5), s = spot(u, v)
            var light: Double
            if let ground = s.ground {
                if ground.colors == Paddies.water.colors { // calm, with long glints that follow the channel
                    let across = abs(v - Paddies.canal) < 0.9, run = across ? u : v, side = across ? v : u
                    light = 0.12 + 0.24 * noise(run / 9, side, 41) + 0.15 * smooth(0, 0.8, s.edge)
                    light += 0.70 * smooth(0.60, 0.86, noise(run / 2.6, side * 1.3, 42)) * (0.25 + 0.75 * smooth(0.25, 0.60, noise(run / 11, across ? 3 : (u / 60).rounded(), 43)))
                } else {
                    light = 0.40 + 0.48 * (noise(u * 1.5, v * 1.5, 44) - 0.5) + 0.3 * smooth(0.4, 0, s.edge)
                }
                p[x, y] = ground.at(light, x, y); continue
            }
            let shades = Paddies.crops[s.crop]
            light = 0.36 + 0.17 * (s.own - 0.5) + 0.19 * (noise(u / 14, v / 14, 46) - 0.5) + 0.24 * (noise(u * 1.7, v * 1.7, 47) - 0.5)
            light += 0.066 * sin((s.own > 0.5 ? u : v) * 2.1 + 1.2 * noise(u / 5, v / 5, 45))         // planted lines
            light += 0.12 * smooth(1.0, 0.2, s.edge) - 0.40 * smooth(1.1, 0.1, s.shade)              // light from the upper left
            let k = j * w + x, wide = 1.35 + 0.7 * noise(age[k] / 9, 0, 48), old = min(1, age[k] / 350)
            if trail[k] < wide { light = max(light, 0.64) + 0.24 * (1 - old) } else if trail[k] < wide + 1.3 { light -= 0.26 * (1 - old / 2) }
            let tone = min(shades.colors.count - 1, Int(shades.place(light, x, y)))
            p[x, y] = shades.colors[tone]
            // Wind: a tuft shows a lighter shade while a wave passes. Some places get more of it than others.
            let gust = smooth(0.28, 0.72, noise(u / 26 + 20, v / 26 + 3, 63))
            guard trail[k] > wide + 1.3, s.edge > 0.5, noise(u * 2.6 + 0.8 * v, v * 1.5, 65) > 0.98 - 0.56 * gust else { continue }
            p[x, y] = shades.colors[max(0, min(tone - 1, shades.colors.count - 3))]
            let way = (u * 0.88 + v * 0.47) / 27 + 1.3 * (noise(u / 36 + 5, v / 36 + 5, 61) - 0.5) + 0.22 * (noise(u / 8, v / 8, 62) - 0.5)
            let needs = 0.42 + 0.42 * Paddies.pick(x, j, 64)
            for step in 0..<Cycle.steps {
                let t = way - Double(step) / Double(Cycle.steps), at = t - t.rounded(.down)
                if smooth(0, 0.62, at) - smooth(0.62, 0.95, at) > needs { p.fall(x, y, step: step, shades) }
            }
        } }
    }

    /// The tiger and its shadow, about 18 pixels long. Its legs are hidden in the rice.
    private static func tiger() -> [[Int]: UInt32] {
        let coat: [UInt32] = [0xd3922a, 0xecb441, 0xf8d777], stripe: UInt32 = 0x86531c
        let turn = atan2(path(0).1 - path(6).1, path(0).0 - path(6).0), c = cos(turn), s = sin(turn)
        enum Part: CaseIterable { case body, head, ear, tail }
        func part(_ a: Double, _ b: Double) -> Part? { // `a` runs from the tail to the nose, `b` to the right
            if hypot(a - 6.0, abs(b) - 2.1) < 0.85 { return .ear }
            if hypot(a - 7.4, b) < 2.45 || hypot(a - 9.6, b) < 1.1 { return .head }
            let half = 2.15 + 0.65 * exp(-pow((a - 2.9) / 1.5, 2)) + 0.60 * exp(-pow((a + 3.6) / 1.6, 2)) - 1.1 * smooth(3.9, 5.2, a) - 1.3 * smooth(-4.8, -6.4, a)
            if a > -6.4, a < 5.4, abs(b) < half { return .body }
            return a <= -5.8 && a > -13 && abs(b - 1.5 * sin((a + 5.8) * 0.42)) < 0.62 ? .tail : nil
        }
        var out: [[Int]: UInt32] = [:]
        for shadow in [true, false] { for y in -16...16 { for x in -16...16 {
            var hits: [Part: Int] = [:], dark = 0, right = 0
            for n in 0..<16 { // 16 points of each pixel, so the outline stays clean
                let X = Double(x) + (Double(n % 4) - 1.5) / 4 - (shadow ? 1.5 : 0), Y = Double(y) + (Double(n / 4) - 1.5) / 4 - (shadow ? 1.5 : 0)
                let a = X * c + Y * s, b = Y * c - X * s
                if let k = part(a, b) { hits[k, default: 0] += 1 }
                if b > 0.9 { right += 1 }
                if (a + 20 - abs(b) * 0.25 + (b > 0 ? 0.9 : 0)).truncatingRemainder(dividingBy: 2.9) < 1.1, abs(b) > (a > -1 ? 0.7 : 0.1) { dark += 1 }
            }
            guard let most = Part.allCases.max(by: { hits[$0, default: 0] < hits[$1, default: 0] }), hits.values.reduce(0, +) >= (most == .tail ? 7 : 8) else { continue }
            if shadow { out[[x, y]] = 0x16301f; continue }
            switch most {
            case .body: out[[x, y]] = dark > 7 ? stripe : right > 8 ? coat[0] : coat[1]
            case .head: out[[x, y]] = Double(x) * c + Double(y) * s > 9 ? 0xf6ead0 : coat[2]
            case .ear: out[[x, y]] = 0x5a3812
            case .tail: out[[x, y]] = (x + y + 40) % 4 == 0 ? stripe : coat[1]
            }
        } } }
        return out
    }
}
