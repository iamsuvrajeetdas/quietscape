import AppKit

/// Something striped sneaks through the rice behind a farmer. He takes the tail for a weed and pulls it. The next time it borrows his hat.
func tigerInTheRice(_ size: CGSize, _ scale: CGFloat) -> Burst {
    let spot = size.width * 0.62, start = size.width * 0.24, seconds = 7.5
    let man = pen(chalk, scale), hat = pen(accent, scale), tail = pen(rgb(240, 178, 74), scale), rice = pen(rgb(134, 172, 96), scale)

    let blades = CGMutablePath()
    for i in 0..<Int(size.width / 6) {
        let x = 3 + 6 * CGFloat(i), tall = 5 + 2.4 * sin(CGFloat(i) * 2.3), bend = 1.6 * sin(CGFloat(i) * 1.7)
        blades.move(to: CGPoint(x: x, y: 1)); blades.addQuadCurve(to: CGPoint(x: x + bend, y: 1 + tall), control: CGPoint(x: x, y: tall * 0.7))
    }
    rice.path = blades

    /// The tail stands `up` points above the ground and ends in a hook.
    func tip(_ x: CGFloat, _ up: CGFloat, _ sway: CGFloat) -> CGPoint { CGPoint(x: x + sway, y: 1 + up) }
    func strand(_ x: CGFloat, _ up: CGFloat, _ sway: CGFloat) -> CGPath {
        let k = min(1, up / 10), low = 4 * k - 3, p = CGMutablePath(), t = CGPoint(x: x + sway, y: low + up) // below the strip while it hides
        p.move(to: CGPoint(x: x - 3 * k, y: low))
        p.addCurve(to: t, control1: CGPoint(x: x + 5 * k, y: low + up * 0.35), control2: CGPoint(x: x + sway - 5 * k, y: low + up * 0.75))
        p.addQuadCurve(to: CGPoint(x: t.x + 3 * k, y: t.y - 1.4 * k), control: CGPoint(x: t.x + 2.2 * k, y: t.y + 1.4 * k))
        return p
    }
    func straw(_ at: CGPoint, _ tilt: CGFloat = 0) -> CGPath {
        let p = CGMutablePath()
        p.move(to: CGPoint(x: at.x - 5.5, y: at.y - 2 * tilt)); p.addLine(to: CGPoint(x: at.x, y: at.y + 3.8)); p.addLine(to: CGPoint(x: at.x + 5.5, y: at.y + 2 * tilt)); p.closeSubpath()
        return p
    }
    func onHead(_ f: Figure) -> CGPoint { CGPoint(x: f.head.x, y: f.head.y + 2.2) }
    func between(_ t: Double, _ a: Double, _ b: Double, _ c: Double, _ d: Double) -> Double { ramp(t, a, b) - ramp(t, c, d) }

    // Act 1: it ducks when he looks. Then he finds it, pulls twice, and it pulls back.
    func looks(_ t: Double) -> Double { between(t, 1.7, 1.9, 2.4, 2.6) + between(t, 3.3, 3.5, 6.5, 6.8) }
    func pull(_ t: Double) -> Double { bump(t, 3.9, 4.4) + bump(t, 4.4, 5.0) }
    func weeder(_ t: Double) -> Figure {
        let bent = between(t, 0.2, 0.6, 1.5, 1.8) + between(t, 3.5, 3.8, 4.9, 5.1), fright = between(t, 5.0, 5.15, 5.9, 6.4)
        var f = Figure(x: spot + 7 * between(t, 5.0, 5.4, 6.2, 7.2), facing: 1 - 2 * looks(t))
        f.crouch = 0.55 * bent; f.lean = 0.5 * bent - 0.45 * pull(t) - 0.15 * fright
        f.arm = 0.35 + 0.75 * bent + 2.2 * fright; f.otherArm = -0.3 + 1.2 * bent - 1.9 * fright
        f.jump = 3 * bump(t, 5.0, 5.6)
        return f
    }
    func creep(_ t: Double) -> (CGFloat, CGFloat, CGFloat) {
        let x = start + (spot - 11 - start) * (0.6 * ramp(t, 0.5, 1.7) + 0.4 * ramp(t, 2.6, 3.2) - ramp(t, 5.9, 7.2))
        let up = 15 * (between(t, 0.3, 0.7, 1.75, 1.9) + between(t, 2.5, 2.8, 5.5, 5.8)) + 8 * bump(t, 4.9, 5.5) - 4 * between(t, 3.4, 3.8, 4.9, 5.0)
        return (x, up, 2.2 * sin(t * 5) * (1 - between(t, 3.5, 3.8, 5.0, 5.3)) + 3 * pull(t))
    }
    // Act 2: the hat goes up while he works. He feels his bare head, looks the wrong way, and it is back.
    func lifted(_ t: Double) -> Double { between(t, 2.2, 2.7, 5.3, 5.8) }
    func planter(_ t: Double) -> Figure {
        let bent = between(t, 0.2, 0.6, 1.2, 1.6), feels = between(t, 3.0, 3.3, 4.0, 4.3) + between(t, 6.0, 6.3, 6.7, 7.1)
        var f = Figure(x: spot, facing: 1)
        f.crouch = 0.55 * bent; f.lean = 0.5 * bent
        f.arm = 0.35 + 0.75 * bent + 2.3 * feels; f.otherArm = -0.3 + 1.2 * bent - 0.7 * between(t, 4.2, 4.5, 5.0, 5.3)
        return f
    }
    func thief(_ t: Double) -> (CGFloat, CGFloat, CGFloat) {
        let x = start + (spot - 9 - start) * between(t, 0.4, 1.7, 6.0, 7.2), high = between(t, 1.6, 2.2, 5.8, 6.2)
        return (x, 12 * between(t, 0.2, 0.6, 6.2, 6.8) + 11 * high + 3 * lifted(t), 5.5 * high - 5 * lifted(t) + 2 * sin(t * 5) * (1 - high))
    }
    func borrowed(_ t: Double) -> CGPath {
        let head = onHead(planter(t)); if t < 2.2 || t > 5.8 { return straw(head) }
        let a = thief(t), b = thief(2.2), now = tip(a.0, a.1, a.2), then = tip(b.0, b.1, b.2) // it hangs on the tail as it was taken
        return straw(CGPoint(x: head.x + now.x - then.x, y: head.y + now.y - then.y), 0.5 * sin(t * 6) * between(t, 2.7, 3.0, 5.0, 5.3))
    }

    return Burst(size: size, seconds: seconds, every: 30, still: [rice], acts: [
        [
            .init(layer: tail, key: "path") { let c = creep($0); return strand(c.0, max(0, c.1), c.2 * min(1, max(0, c.1) / 10)) },
            .init(layer: man, key: "path") { weeder($0).body },
            .init(layer: hat, key: "path") { straw(CGPoint(x: onHead(weeder($0)).x, y: onHead(weeder($0)).y + 1.5 * bump($0, 5.05, 5.7))) },
        ],
        [
            .init(layer: tail, key: "path") { let c = thief($0); return strand(c.0, c.1, c.2 * min(1, c.1 / 10)) },
            .init(layer: man, key: "path") { planter($0).body },
            .init(layer: hat, key: "path") { borrowed($0) },
        ],
    ])
}
