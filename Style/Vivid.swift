import AppKit
import CoreVideo
import IOSurface

/// The vivid style in code: a small picture of square pixels, and color cycling to move one part of it. STYLE.md explains it.

/// The colors of one material, in order, so that neighbors look alike. Two neighbors are mixed in a fixed
/// pattern of pixels and never blended. The order is what lets color cycling look like movement.
struct Shades {
    let colors: [UInt32]
    init(_ hex: UInt32...) { colors = hex }

    /// `t` runs from the first shade (0) to the last (1).
    func at(_ t: Double, _ x: Int, _ y: Int) -> UInt32 { colors[min(colors.count - 1, Int(place(t, x, y)))] }

    func place(_ t: Double, _ x: Int, _ y: Int) -> Double {
        min(1, max(0, t)) * Double(colors.count - 1) + Shades.pattern[(y & 3) * 4 + (x & 3)]
    }
    private static let pattern = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5].map { (Double($0) + 0.5) / 16 }
}

/// A picture in square pixels, roughly 300 to 450 rows tall. Rows count up from the bottom.
struct Pixels {
    let w: Int, h: Int, side: CGFloat // `side` is the size of one pixel in points
    fileprivate let page: IOSurface // painted in place, so there is no second copy to throw away. Copies of the picture share it.
    private(set) var moving: [Moving] = []
    private(set) var passing: [Passing] = []

    /// A pixel that something passes, such as a snowflake. It shows `color` during one step of the cycle.
    struct Passing { let x: Int16, y: Int16, step: UInt8, color: UInt32 }

    /// A pixel that cycles: its place among the shades in half steps, and where it is in the cycle.
    struct Moving { let x: Int16, y: Int16, place: UInt8, turn: UInt8 } // small, there are about 50,000

    /// `side` 1 gives one pixel for each unit of `size`, however large the screen is. The dotted scenes need that.
    init(_ size: CGSize, side: CGFloat? = nil) {
        self.side = side ?? max(1, (size.height / 369).rounded())
        let side = self.side
        w = max(1, Int((size.width / side).rounded(.up)))
        h = max(1, Int((size.height / side).rounded(.up)))
        page = surface(w, h) // stays locked while it is painted
        moving.reserveCapacity(w * h / 4)
    }

    subscript(x: Int, y: Int) -> UInt32 {
        get { page.line(h - 1 - y)[x] }
        nonmutating set { if x >= 0, x < w, y >= 0, y < h { page.line(h - 1 - y)[x] = 0xFF000000 | newValue } }
    }

    /// Marks a pixel as moving. Anything drawn over it later stays still. `turn` counts whole cycles.
    mutating func cycle(_ x: Int, _ y: Int, _ t: Double, _ shades: Shades, turn: Double) {
        guard x >= 0, x < w, y >= 0, y < h else { return }
        page.line(h - 1 - y)[x] = 0 // see-through marks it as moving
        let step = Int(((turn - turn.rounded(.down)) * Double(Cycle.steps)).rounded(.down)) % Cycle.steps
        moving.append(.init(x: Int16(x), y: Int16(y), place: UInt8(shades.place(t, x, y) * 2), turn: UInt8(step)))
    }
}

extension Pixels {
    /// Lets something fall through a pixel at one step of the cycle, in the lightest of `shades` that is one
    /// step away from what is behind it. Pixels that are already as light stay as they are.
    mutating func fall(_ x: Int, _ y: Int, step: Int, _ shades: Shades) {
        guard x >= 0, x < w, y >= 0, y < h else { return }
        func far(_ c: UInt32) -> (Int, Int) {
            let d = [0, 8, 16].map { Int(c >> $0 & 255) - Int(self[x, y] >> $0 & 255) }
            return (d.min()!, d.max()!)
        }
        guard let c = shades.colors.last(where: { far($0).1 <= 48 && far($0).0 >= 14 }) else { return }
        passing.append(.init(x: Int16(x), y: Int16(y), step: UInt8(step % Cycle.steps), color: c))
    }
}

/// Color cycling, the way old games moved water: every pixel stays where it is, and the colors walk through it.
/// The ten steps are made once and only cover the rows that move. Handing over a ready step costs almost nothing;
/// recoloring at every step cost about ten times the energy.
final class Cycle: Moving {
    static let steps = 10
    let layer = CALayer()
    private let strip = CALayer()
    private var pages: [IOSurface] = []
    private var ticks = 0
    let pace = 3 // ticks per step, so one cycle takes 3 seconds

    /// `shades` belongs to the pixels marked with `cycle`. A picture with only passing things needs none.
    init(_ picture: Pixels, _ shades: Shades = Shades(0)) {
        let p = picture
        defer { p.page.unlock(options: [], seed: nil) }
        let spots = p.moving.filter { p[Int($0.x), Int($0.y)] == 0 } // the rest has something in front of it
        let wave = (0..<Cycle.steps).map { 0.25 + 0.5 * sin(Double($0) / Double(Cycle.steps) * 2 * .pi) }
        func color(_ s: Pixels.Moving, _ step: Int) -> UInt32 {
            let v = Double(s.place) / 2 + wave[(Int(s.turn) - step + Cycle.steps) % Cycle.steps]
            return shades.colors[min(shades.colors.count - 1, max(0, Int(v)))]
        }
        layer.anchorPoint = .zero
        for l in [layer, strip] { l.magnificationFilter = .nearest; l.isOpaque = true }
        layer.frame = CGRect(x: 0, y: 0, width: CGFloat(p.w) * p.side, height: CGFloat(p.h) * p.side)
        layer.contents = p.page
        let rows = spots.map { Int($0.y) } + p.passing.map { Int($0.y) }, cols = spots.map { Int($0.x) } + p.passing.map { Int($0.x) }
        guard let low = rows.min(), let high = rows.max(), let left = cols.min(), let right = cols.max() else { return }
        let w = right - left + 1, h = high - low + 1
        strip.frame = CGRect(x: CGFloat(left) * p.side, y: CGFloat(low) * p.side, width: CGFloat(w) * p.side, height: CGFloat(h) * p.side)
        layer.addSublayer(strip)
        for step in 0..<Cycle.steps {
            let page = surface(w, h)
            for y in low...high { page.line(high - y).update(from: p.page.line(p.h - 1 - y) + left, count: w) }
            for s in spots { page.line(high - Int(s.y))[Int(s.x) - left] = 0xFF000000 | color(s, step) }
            for f in p.passing where f.step == step { page.line(high - Int(f.y))[Int(f.x) - left] = 0xFF000000 | f.color }
            page.unlock(options: [], seed: nil)
            pages.append(page)
        }
        strip.contents = pages[0]
    }

    private var step: Int { ticks / pace % Cycle.steps }

    func tick() {
        ticks += 1
        if ticks % pace == 0, !pages.isEmpty { strip.contents = pages[step] }
    }

    var inStep: Bool { pages.isEmpty || strip.contents as? IOSurface === pages[step] }
}

/// Shared with the screen as it is, so there is no second copy in memory.
private func surface(_ w: Int, _ h: Int) -> IOSurface {
    let s = IOSurface(properties: [.width: w, .height: h, .bytesPerElement: 4, .pixelFormat: kCVPixelFormatType_32BGRA])!
    s.setAttachment(CGColorSpace(name: CGColorSpace.sRGB)!.copyPropertyList()!, forKey: kIOSurfaceColorSpace as String)
    s.lock(options: [], seed: nil)
    return s
}
private extension IOSurface { // line 0 is the top one
    func line(_ y: Int) -> UnsafeMutablePointer<UInt32> { baseAddress.advanced(by: y * bytesPerRow).assumingMemoryBound(to: UInt32.self) }
}

/// Smooth values from 0 to 1 that look random but are the same every time.
func noise(_ x: Double, _ y: Double, _ seed: Int) -> Double {
    func v(_ a: Int, _ b: Int) -> Double {
        var n = UInt64(bitPattern: Int64(a &* 374_761_393 &+ b &* 668_265_263 &+ seed &* 1_442_695_041))
        n = (n ^ (n >> 13)) &* 1_274_126_177
        return Double((n ^ (n >> 16)) & 0xFFFF) / 65535
    }
    let a = Int(x.rounded(.down)), b = Int(y.rounded(.down)), fx = x - Double(a), fy = y - Double(b)
    let u = fx * fx * (3 - 2 * fx), w = fy * fy * (3 - 2 * fy)
    return (v(a, b) * (1 - u) + v(a + 1, b) * u) * (1 - w) + (v(a, b + 1) * (1 - u) + v(a + 1, b + 1) * u) * w
}

/// Noise with finer and finer detail, for clouds, rock and grass.
func rough(_ x: Double, _ y: Double, _ seed: Int) -> Double {
    0.53 * noise(x, y, seed) + 0.27 * noise(x * 2.03, y * 2.03, seed + 1) + 0.13 * noise(x * 4.1, y * 4.1, seed + 2) + 0.07 * noise(x * 8.3, y * 8.3, seed + 3)
}
