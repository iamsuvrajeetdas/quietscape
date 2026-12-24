import AppKit

/// A roof leaks into a bucket, until the leak moves over someone's head. They wear the bucket.
/// The next time they step aside, and the leak comes along.
func leakyRoof(_ size: CGSize, _ scale: CGFloat) -> Burst {
    let x = size.width / 2, body = pen(chalk, scale), bucket = pen(accent, scale), water = pen(rgb(122, 162, 196), scale)

    /// `turn` is 0 for a standing bucket and 1 for one that is upside down.
    func pail(_ at: CGPoint, _ turn: Double) -> CGPath {
        let p = CGMutablePath(), up = CGFloat(1 - 2 * turn)
        func corner(_ dx: CGFloat, _ dy: CGFloat) -> CGPoint { CGPoint(x: at.x + dx, y: at.y + dy * up) }
        p.move(to: corner(-4.6, 4)); p.addLine(to: corner(-3.2, -4)); p.addLine(to: corner(3.2, -4)); p.addLine(to: corner(4.6, 4)); p.closeSubpath()
        return p
    }
    /// One drop for each `start`. It falls for 0.4 seconds, then two small ones jump off.
    func drops(_ t: Double, _ all: [(start: Double, x: CGFloat, floor: CGFloat)]) -> CGPath {
        let p = CGMutablePath()
        for d in all {
            let k = (t - d.start) / 0.4, falls = k >= 0 && k < 1, s = (t - d.start - 0.4) / 0.25, jumps = s >= 0 && s < 1
            let y = falls ? size.height - (size.height - d.floor) * k * k : 45 // hidden drops wait above the strip
            p.move(to: CGPoint(x: d.x, y: y)); p.addLine(to: CGPoint(x: d.x, y: y + 2))
            for side in [-1, 1] as [CGFloat] {
                let q = jumps ? CGPoint(x: d.x + side * (1.5 + 4 * s), y: d.floor + 6 * s * (1 - s) + 0.5) : CGPoint(x: d.x, y: 45)
                p.move(to: q); p.addLine(to: CGPoint(x: q.x, y: q.y + 0.6))
            }
        }
        return p
    }
    let stands = CGPoint(x: x + 17, y: 6.5), brim: CGFloat = 11

    // First: the bucket goes on the head.
    func worn(_ t: Double) -> Double { ramp(t, 3.1, 3.8) - ramp(t, 5.7, 6.4) }
    func first(_ t: Double) -> Figure {
        var f = Figure(x: x, facing: 1)
        f.crouch = 0.35 * bump(t, 2.5, 3) + 0.1 * bump(t, 2.9, 3.6)
        f.lean = 0.12 * bump(t, 0.5, 2) + 0.35 * bump(t, 2.8, 3.5) + 0.3 * bump(t, 5.9, 6.6)
        f.arm += 0.9 * bump(t, 2.8, 3.5) + 2.1 * worn(t)
        f.otherArm -= 0.6 * (ramp(t, 3.9, 4.2) - ramp(t, 5.2, 5.6))
        return f
    }
    func carried(_ t: Double) -> CGPath {
        let k = worn(t), head = first(t).head, on = CGPoint(x: head.x, y: head.y + 2.5)
        return pail(CGPoint(x: stands.x + (on.x - stands.x) * k, y: stands.y + (on.y - stands.y) * k), ramp(k, 0.2, 0.9))
    }
    let still = Figure(x: x, facing: 1).head
    let wears: [Burst.Track] = [
        .init(layer: body, key: "path") { first($0).body },
        .init(layer: bucket, key: "path") { carried($0) },
        .init(layer: water, key: "path") { drops($0, [(0.3, stands.x, brim), (1.1, stands.x, brim), (2.1, x, still.y + 4), (4, x, still.y + 7), (4.8, x, still.y + 7)]) }]

    // Then: the leak follows. They shake a fist at the roof and go back.
    func aside(_ t: Double) -> CGFloat { -20 * ramp(t, 2.0, 2.5) - 20 * ramp(t, 3.3, 3.8) + 40 * ramp(t, 5.7, 6.6) }
    func second(_ t: Double) -> Figure {
        var f = Figure(x: x + aside(t), facing: 1)
        f.crouch = 0.35 * bump(t, 1.4, 1.9) + 0.35 * bump(t, 2.9, 3.3) + 0.35 * bump(t, 4.3, 4.7)
        f.jump = 1.5 * (bump(t, 2.0, 2.5) + bump(t, 3.3, 3.8))
        f.arm += (ramp(t, 4.7, 4.9) - ramp(t, 5.5, 5.8)) * (2.5 + 0.35 * sin(t * 20))
        return f
    }
    let follows: [Burst.Track] = [
        .init(layer: body, key: "path") { second($0).body },
        .init(layer: bucket, key: "path") { _ in pail(stands, 0) },
        .init(layer: water, key: "path") { drops($0, [(0.3, stands.x, brim), (1.0, x, still.y + 4), (2.5, x - 20, still.y + 4), (3.9, x - 40, still.y + 4), (6.4, stands.x, brim)].map { ($0.0, $0.1, $0.2) }) }]
    return Burst(size: size, seconds: 7.2, every: 30, acts: [wears, follows])
}
