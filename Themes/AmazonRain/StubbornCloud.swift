import AppKit

/// A small cloud rains on a stick figure. It stops when the umbrella opens and starts again when it closes.
/// The next time it keeps raining, and the wind turns the umbrella inside out.
func stubbornCloud(_ size: CGSize, _ scale: CGFloat) -> Burst {
    let x = size.width / 2, small: CGFloat = 0.72 // the cloud and the umbrella need room above the figure
    let body = pen(chalk, scale), cloud = pen(chalk, scale), umbrella = pen(accent, scale), water = pen(rgb(127, 184, 214), scale)

    let puffs = CGMutablePath()
    puffs.move(to: CGPoint(x: x - 12, y: 26.5))
    puffs.addCurve(to: CGPoint(x: x - 7, y: 30), control1: CGPoint(x: x - 16.5, y: 26.5), control2: CGPoint(x: x - 14.5, y: 31.5))
    puffs.addCurve(to: CGPoint(x: x + 5, y: 30), control1: CGPoint(x: x - 5, y: 33.4), control2: CGPoint(x: x + 3, y: 33.4))
    puffs.addCurve(to: CGPoint(x: x + 12, y: 26.5), control1: CGPoint(x: x + 13, y: 32), control2: CGPoint(x: x + 16, y: 26.5))
    puffs.closeSubpath()
    cloud.path = puffs

    /// One moment. `up` raises the umbrella, `open` spreads it, `flip` turns it inside out.
    struct Moment { var figure: Figure, up = 0.0, open = 0.0, flip = 0.0 }

    func shrunk(_ p: CGPoint) -> CGPoint { CGPoint(x: x + (p.x - x) * small, y: p.y * small) }
    func tip(_ m: Moment) -> CGPoint {
        let hand = shrunk(m.figure.hand), angle = .pi * (1 - m.up) - 0.3 * m.up // points down when closed
        return CGPoint(x: hand.x + 6 * sin(angle), y: hand.y + 6 * cos(angle))
    }
    func shape(_ m: Moment) -> CGPath {
        let hand = shrunk(m.figure.hand), end = tip(m), p = CGMutablePath()
        let along = CGPoint(x: (end.x - hand.x) / 6, y: (end.y - hand.y) / 6)
        let wide = 0.8 + 8.7 * m.open, deep = 4.5 - 0.7 * m.open - 7.5 * m.flip
        func rib(_ side: CGFloat, _ out: CGFloat, _ down: CGFloat) -> CGPoint {
            CGPoint(x: end.x + along.y * side * out - along.x * down, y: end.y - along.x * side * out - along.y * down)
        }
        p.move(to: rib(-1, wide, deep))
        p.addQuadCurve(to: end, control: rib(-1, wide * 0.75, deep * 0.1))
        p.addQuadCurve(to: rib(1, wide, deep), control: rib(1, wide * 0.75, deep * 0.1))
        p.move(to: end); p.addLine(to: hand)
        return p
    }

    /// Nine streams of drops. Each drop falls from the cloud to whatever is under it.
    func drops(_ t: Double, _ m: Moment, _ raining: (Double) -> Bool) -> CGPath {
        let p = CGMutablePath(), fall = 0.5, head = shrunk(m.figure.head)
        for i in 0..<9 {
            let at = x + CGFloat(i - 4) * 2.9, late = Double(i * 5 % 9) / 9
            let k = (t / fall + late).truncatingRemainder(dividingBy: 1), y = 24 - 23 * k
            var floor: CGFloat = 2
            if abs(at - head.x) < 3.5 { floor = head.y + 4 }
            if m.open > 0.5, m.flip < 0.5, abs(at - tip(m).x) < 9 { floor = tip(m).y }
            let shown = raining(t - k * fall) && y > floor
            // Hidden drops wait above the strip, so the path always has the same number of points.
            p.move(to: CGPoint(x: at, y: shown ? y : 45)); p.addLine(to: CGPoint(x: at, y: shown ? y + 1.8 : 46.8))
        }
        return p
    }

    func act(_ raining: @escaping (Double) -> Bool, _ moment: @escaping (Double) -> Moment) -> [Burst.Track] {
        [.init(layer: body, key: "path") { t in
            var shrink = CGAffineTransform(a: small, b: 0, c: 0, d: small, tx: x * (1 - small), ty: 0)
            return moment(t).figure.body.copy(using: &shrink)!
        },
         .init(layer: umbrella, key: "path") { shape(moment($0)) },
         .init(layer: water, key: "path") { drops($0, moment($0), raining) }]
    }

    /// Hunched while it rains on them.
    func person(_ wet: Double, up: Double, open: Double) -> Moment {
        var f = Figure(x: x, facing: 1)
        f.crouch = 0.3 * wet
        f.lean = 0.35 * wet
        f.arm += 2.3 * up
        return Moment(figure: f, up: up, open: open)
    }
    let tricked = act({ (0.2..<1.7).contains($0) || (3.9..<5.6).contains($0) }) { t in
        let wet = ramp(t, 0.6, 0.9) - ramp(t, 1.3, 1.7) + ramp(t, 4.3, 4.7) - ramp(t, 6, 6.7)
        var m = person(wet, up: ramp(t, 1.1, 1.6) - ramp(t, 3.3, 3.8), open: ramp(t, 1.4, 1.7) - ramp(t, 3.1, 3.4))
        m.figure.otherArm -= 1.4 * (ramp(t, 2.1, 2.4) - ramp(t, 2.8, 3.1)) // feels for drops
        return m
    }
    let blown = act({ (0.2..<5).contains($0) }) { t in
        let wet = ramp(t, 0.6, 0.9) - ramp(t, 1.3, 1.7) + ramp(t, 3.5, 3.9) - ramp(t, 5.6, 6.3)
        var m = person(wet, up: ramp(t, 1.1, 1.6) - ramp(t, 5.5, 6), open: ramp(t, 1.4, 1.7) - ramp(t, 5.2, 5.5))
        m.flip = ramp(t, 2.8, 2.95) - ramp(t, 5.2, 5.5)
        m.figure.lean -= 0.5 * bump(t, 2.7, 3.4)
        m.figure.jump = 2 * bump(t, 2.8, 3.1)
        m.figure.otherArm -= 1.6 * bump(t, 2.7, 3.5)
        return m
    }
    return Burst(size: size, seconds: 7, every: 30, still: [cloud], acts: [tricked, blown])
}
