import AppKit

/// A boy flies a kite from a blue roof. A gust lifts him off his feet. Next time a crow sits down on the string.
func kiteOnTheRoof(_ size: CGSize, _ scale: CGFloat) -> Burst {
    let home = size.width * 0.74, seconds = 7.0
    let roof = pen(rgb(122, 166, 196), scale), boy = pen(chalk, scale), string = pen(chalk, scale, width: 1), kite = pen(rgb(240, 150, 84), scale), crow = pen(chalk, scale)
    let walls = CGMutablePath()
    walls.addLines(between: [CGPoint(x: home - 26, y: 0), CGPoint(x: home - 26, y: 4), CGPoint(x: home - 23, y: 4), CGPoint(x: home - 23, y: 1.5), CGPoint(x: home + 23, y: 1.5), CGPoint(x: home + 23, y: 4), CGPoint(x: home + 26, y: 4), CGPoint(x: home + 26, y: 0)])
    roof.path = walls

    func diamond(_ c: CGPoint, _ tilt: CGFloat) -> CGPath {
        func at(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: c.x + x * cos(tilt) - y * sin(tilt), y: c.y + x * sin(tilt) + y * cos(tilt)) }
        let p = CGMutablePath()
        p.addLines(between: [at(0, 6), at(5, 0), at(0, -6), at(-5, 0)]); p.closeSubpath()
        p.move(to: at(0, 6)); p.addLine(to: at(0, -6))
        p.move(to: at(0, -6)); p.addQuadCurve(to: at(-3, -11), control: at(3, -8)) // tail
        return p
    }
    func line(_ a: CGPoint, _ b: CGPoint, _ sag: CGFloat, at t: CGFloat = 0.5) -> CGPath {
        let p = CGMutablePath(), low = CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t - sag)
        p.addLines(between: [a, low, b])
        return p
    }
    func slack(_ a: CGPoint, _ b: CGPoint, _ sag: CGFloat) -> CGPath {
        let p = CGMutablePath()
        p.move(to: a); p.addQuadCurve(to: b, control: CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2 - sag))
        return p
    }
    func sway(_ t: Double) -> CGFloat { sin(t * 2 * .pi / seconds * 2) }

    // Act 1: the gust pulls the string tight, and he hangs on it for a moment.
    func gust(_ t: Double) -> Double { ramp(t, 1.4, 2.2) - ramp(t, 4.3, 5.2) }
    func flyer(_ t: Double) -> Figure {
        let g = gust(t)
        var f = Figure(x: home - 14 * g + 1.2 * g * sin(t * 5), facing: -1)
        f.jump = 5.5 * g + 0.8 * g * sin(t * 4)
        f.arm = 1.9 + 0.7 * g; f.otherArm = 1.5 + 1.0 * g
        f.lean = -0.22 * bump(t, 0.7, 1.7) + 0.35 * g
        f.crouch = 0.6 * bump(t, 5.0, 5.7)
        return f
    }
    func high(_ t: Double) -> CGPoint { CGPoint(x: size.width * 0.36 - 22 * gust(t) + 3 * sway(t), y: 19 + 2.5 * gust(t) + 1.2 * sin(t * 2 * .pi / seconds * 3)) }

    // Act 2: the crow lands on the string, the kite sinks, he tugs, and the crow leaves with a hop.
    func sits(_ t: Double) -> Double { ramp(t, 1.5, 1.8) - ramp(t, 4.4, 4.6) }
    func tugger(_ t: Double) -> Figure {
        let pull = bump(t, 2.6, 3.2) + bump(t, 3.3, 3.8) + 1.4 * bump(t, 3.9, 4.6)
        var f = Figure(x: home + 3 * pull, facing: -1)
        f.arm = 1.9 - 0.3 * sits(t); f.otherArm = 1.5
        f.lean = -0.35 * pull; f.crouch = 0.35 * pull
        return f
    }
    func low(_ t: Double) -> CGPoint { CGPoint(x: size.width * 0.36 + 5 * sits(t) + 3 * sway(t), y: 19 - 4 * sits(t) + 1.2 * sin(t * 2 * .pi / seconds * 3)) }
    func perch(_ t: Double) -> CGPoint { let a = low(t), b = tugger(t).hand; return CGPoint(x: a.x + (b.x - a.x) * 0.5, y: a.y + (b.y - a.y) * 0.5 - 4 * sits(t)) }
    func bird(_ t: Double) -> CGPath {
        let come = ramp(t, 0.3, 1.6), go = ramp(t, 4.4, 5.9), p = CGMutablePath()
        let start = CGPoint(x: -20, y: 30), end = CGPoint(x: size.width + 20, y: 31), s = perch(min(max(t, 1.5), 4.5))
        let x = start.x + (s.x - start.x) * come + (end.x - s.x) * go, y = start.y + (s.y + 3 - start.y) * come + (end.y - s.y - 3) * pow(go, 0.6)
        let wing = (1 - sits(t)) * sin(t * 16) * 4.5
        p.move(to: CGPoint(x: x - 6, y: y - 0.5)); p.addQuadCurve(to: CGPoint(x: x + 3, y: y + 2.5), control: CGPoint(x: x - 1, y: y - 2.5)) // tail and belly
        p.addLine(to: CGPoint(x: x + 6, y: y + 2)); p.addLine(to: CGPoint(x: x + 2.5, y: y + 4)) // beak
        p.addQuadCurve(to: CGPoint(x: x - 6, y: y - 0.5), control: CGPoint(x: x - 1, y: y + 3))
        if sits(t) < 0.9 { p.move(to: CGPoint(x: x, y: y + 2)); p.addLine(to: CGPoint(x: x - 3, y: y + 3 + wing)) }
        return p
    }

    return Burst(size: size, seconds: seconds, every: 30, still: [roof], acts: [
        [
            .init(layer: kite, key: "path") { diamond(high($0), 0.25 + 0.12 * sway($0)) },
            .init(layer: string, key: "path") { slack(high($0), flyer($0).hand, 5 * (1 - gust($0))) },
            .init(layer: boy, key: "path") { flyer($0).body },
            .init(layer: crow, key: "path") { _ in bird(0) },
        ],
        [
            .init(layer: kite, key: "path") { diamond(low($0), 0.25 + 0.12 * sway($0) - 0.3 * sits($0)) },
            .init(layer: string, key: "path") { t in sits(t) > 0 ? line(low(t), CGPoint(x: tugger(t).hand.x, y: tugger(t).hand.y), 2.5 + 1.5 * sits(t)) : slack(low(t), tugger(t).hand, 5) },
            .init(layer: boy, key: "path") { tugger($0).body },
            .init(layer: crow, key: "path") { bird($0) },
        ],
    ])
}
