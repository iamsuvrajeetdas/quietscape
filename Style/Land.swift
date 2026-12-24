import AppKit

/// Where you stand and look. The view is a real perspective: `horizon` high in the picture means you look down.
struct Camera {
    var x = 0.0
    var z = 0.0
    var eye: Double
    var yaw = 0.0
    var horizon: Double
    var focal = 1.1
}

/// A landscape in metres, painted into square pixels from any viewpoint.
struct Land {
    struct Spot { let px: Int, py: Int, x: Double, z: Double, y: Double, depth: Double, gx: Double, gz: Double, tag: Double, below: Double }
    var p: Pixels
    let cam: Camera, W: Double, H: Double, f: Double, hor: Double, unit: Double
    private let s: Double, c: Double
    var depth: [Float]

    init(_ size: CGSize, _ cam: Camera, side: CGFloat? = nil) {
        p = Pixels(size, side: side); self.cam = cam
        W = Double(p.w); H = Double(p.h); f = cam.focal * H; hor = cam.horizon * H; unit = H / 369
        s = sin(cam.yaw); c = cos(cam.yaw)
        depth = [Float](repeating: 1e9, count: p.w * p.h)
    }

    func spot(_ x: Double, _ y: Double, _ z: Double) -> (x: Double, y: Double, d: Double) {
        let ax = x - cam.x, az = z - cam.z, d = ax * s + az * c, r = ax * c - az * s
        return (W / 2 + f * r / max(d, 0.1), hor + f * (y - cam.eye) / max(d, 0.1), d)
    }

    /// Paints the ground column by column, from near to far. `height` gives the height and any second value the painter wants back.
    mutating func ground(near: Double, far: Double, height: (Double, Double) -> (Double, Double), paint: (inout Pixels, Spot) -> Void) {
        var zs = [near], z = near
        while z < far { z += max(0.05, z * z / (f * min(cam.eye, 7 + z * 0.8)) * 0.6); zs.append(z) }
        var before = [Double](repeating: 0, count: zs.count)
        for x in -1..<p.w {
            let a = (Double(x) + 0.5 - W / 2) / f, dx = a * c + s, dz = c - a * s
            var top = -1, last = 0.0
            for k in zs.indices {
                let d = zs[k], wx = cam.x + dx * d, wz = cam.z + dz * d, (y, tag) = height(wx, wz)
                let gr = (y - before[k]) / (d / f), gf = k > 0 ? (y - last) / (d - zs[k - 1]) : 0
                before[k] = y; last = y
                guard x >= 0, top < p.h - 1 else { continue }
                let row = min(p.h - 1, Int((hor + f * (y - cam.eye) / d).rounded(.down)))
                if row <= top { continue }
                for r in max(0, top + 1)...max(0, row) {
                    depth[r * p.w + x] = Float(d)
                    paint(&p, Spot(px: x, py: r, x: wx, z: wz, y: y, depth: d, gx: gr * c + gf * s, gz: gf * c - gr * s, tag: tag, below: Double(row - r)))
                }
                top = row
            }
        }
    }

    func hidden(_ x: Int, _ y: Int, _ d: Double) -> Bool { x < 0 || x >= p.w || y < 0 || y >= p.h || Double(depth[y * p.w + x]) < d }

    mutating func dot(_ x: Int, _ y: Int, _ d: Double, _ color: UInt32) { if !hidden(x, y, d) { p[x, y] = color; depth[y * p.w + x] = Float(d) } }

    /// A flat face with corners in metres. `light` gets the place inside the face's box, both from 0 to 1.
    mutating func face(_ corners: [(Double, Double, Double)], far: Bool = false, _ color: (Double, Double, Int, Int) -> UInt32) {
        let v = corners.map { spot($0.0, $0.1, $0.2) }
        guard v.allSatisfy({ $0.d > 1 }) else { return }
        let d = (far ? v.map(\.d).max()! : v.map(\.d).min()!) - 0.5, x0 = v.map(\.x).min()!, x1 = v.map(\.x).max()!, y0 = v.map(\.y).min()!, y1 = v.map(\.y).max()!
        guard x1 >= 0, x0 < W, y1 >= 0, y0 < H else { return }
        for y in stride(from: max(0, Int(y0)), through: min(p.h - 1, Int(y1)), by: 1) {
            let cy = min(y1 - 0.01, max(y0 + 0.01, Double(y) + 0.5)); var lo = 1e9, hi = -1e9
            for i in v.indices {
                let a = v[i], b = v[(i + 1) % v.count]
                if (a.y <= cy) != (b.y <= cy) { let x = a.x + (cy - a.y) / (b.y - a.y) * (b.x - a.x); lo = min(lo, x); hi = max(hi, x) }
            }
            guard lo <= hi, hi >= 0, lo < W else { continue }
            let from = max(0, Int(lo.rounded())), to = min(p.w - 1, max(Int(lo.rounded()), Int(hi.rounded()) - 1))
            if from > to { continue }
            for x in from...to {
                dot(x, y, d, color((Double(x) + 0.5 - x0) / max(1, x1 - x0), (cy - y0) / max(1, y1 - y0), x, y))
            }
        }
    }

    /// An upright block on any outline, given counterclockwise seen from above. Only the sides that face you are painted.
    mutating func block(_ outline: [(Double, Double)], _ y0: Double, _ y1: Double, top: (Double, Double, Int, Int) -> UInt32, side: (Double, Double, Double, Int, Int) -> UInt32) {
        let n = outline.count
        for i in 0..<n {
            let a = outline[i], b = outline[(i + 1) % n], nx = b.1 - a.1, nz = a.0 - b.0
            if (a.0 - cam.x) * nx + (a.1 - cam.z) * nz >= 0 { continue }
            let turn = atan2(nz, nx)
            face([(a.0, y0, a.1), (b.0, y0, b.1), (b.0, y1, b.1), (a.0, y1, a.1)]) { u, v, x, y in side(turn, u, v, x, y) }
        }
        if cam.eye > y1 { face(outline.map { ($0.0, y1, $0.1) }, far: true, top) }
    }
}

func ring(_ x: Double, _ z: Double, _ r: Double, _ n: Int, turn: Double = 0) -> [(Double, Double)] {
    (0..<n).map { let a = Double($0) / Double(n) * 2 * .pi + turn; return (x + r * cos(a), z + r * sin(a)) }
}
func rect(_ x: Double, _ z: Double, _ w: Double, _ d: Double, turn: Double = 0) -> [(Double, Double)] {
    [(-w / 2, -d / 2), (w / 2, -d / 2), (w / 2, d / 2), (-w / 2, d / 2)].map { (x + $0.0 * cos(turn) - $0.1 * sin(turn), z + $0.0 * sin(turn) + $0.1 * cos(turn)) }
}
func smooth(_ a: Double, _ b: Double, _ x: Double) -> Double { let t = min(1, max(0, (x - a) / (b - a))); return t * t * (3 - 2 * t) }
