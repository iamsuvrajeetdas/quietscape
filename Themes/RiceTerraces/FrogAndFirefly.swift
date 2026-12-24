import AppKit

/// A frog on a lily pad wants the firefly. It jumps and misses, and the firefly takes a seat on its head.
/// Next time it tries its tongue, and the firefly simply flies a loop around it.
func frogAndFirefly(_ size: CGSize, _ scale: CGFloat) -> Burst {
    let home = CGPoint(x: size.width * 0.38, y: 5), hover = CGPoint(x: home.x + 40, y: 17)
    let frog = pen(chalk, scale), tongue = pen(accent, scale), fly = pen(rgb(255, 214, 120), scale, width: 2), pond = pen(rgb(150, 196, 128), scale)

    let water = CGMutablePath()
    water.move(to: CGPoint(x: home.x - 13, y: 3.5)); water.addLine(to: CGPoint(x: home.x + 13, y: 3.5)) // the pad
    for (x, long) in [(-52, 14), (-30, 8), (28, 10), (54, 18), (84, 8)] as [(CGFloat, CGFloat)] {
        water.move(to: CGPoint(x: home.x + x, y: 2)); water.addLine(to: CGPoint(x: home.x + x + long, y: 2))
    }
    pond.path = water

    /// `stretch` is 0 sitting and 1 in the air; `look` turns the eye up.
    func body(_ stretch: CGFloat, _ look: CGFloat) -> CGPath {
        let p = CGMutablePath()
        p.move(to: CGPoint(x: -7 - stretch, y: 2))
        p.addCurve(to: CGPoint(x: 7.5, y: 6 + stretch), control1: CGPoint(x: -6, y: 9), control2: CGPoint(x: 1, y: 10 + stretch))
        p.addCurve(to: CGPoint(x: -7 - stretch, y: 2), control1: CGPoint(x: 8, y: 2), control2: CGPoint(x: 0, y: 1))
        p.addEllipse(in: CGRect(x: 1.5, y: 7.5 + stretch, width: 4.5, height: 4.5))
        p.addEllipse(in: CGRect(x: 3.6, y: 9.4 + stretch + look, width: 0.6, height: 0.6))
        p.move(to: CGPoint(x: -4, y: 3)) // back leg
        p.addLine(to: CGPoint(x: -8 - 2 * stretch, y: 3 - 3 * stretch)); p.addLine(to: CGPoint(x: -4 - 7 * stretch, y: -5 * stretch))
        p.move(to: CGPoint(x: 4, y: 3)) // front leg
        p.addLine(to: CGPoint(x: 5.5 + 3 * stretch, y: 3 * stretch))
        return p
    }
    func spark(_ p: CGPoint) -> CGPath {
        let s = CGMutablePath()
        s.move(to: CGPoint(x: p.x - 0.8, y: p.y)); s.addLine(to: CGPoint(x: p.x + 0.8, y: p.y))
        return s
    }
    func mix(_ a: CGPoint, _ b: CGPoint, _ k: Double) -> CGPoint { CGPoint(x: a.x + (b.x - a.x) * k, y: a.y + (b.y - a.y) * k) }
    func lick(_ from: CGPoint, _ to: CGPoint) -> CGPath {
        let p = CGMutablePath()
        p.move(to: from); p.addLine(to: to)
        return p
    }

    let seconds = 6.0, mouth = CGPoint(x: home.x + 7.5, y: home.y + 5), seat = CGPoint(x: home.x + 3.8, y: home.y + 14.5)
    func shiver(_ t: Double) -> CGFloat { sin(t / seconds * 12 * .pi) } // whole waves, so it ends where it starts

    // Act 1: up and past the firefly, down again, and there it sits.
    func leap(_ t: Double) -> CGPoint { CGPoint(x: home.x + 26 * bump(t, 1, 2.2), y: home.y + 11 * bump(t, 1, 2.2)) }
    func dodge(_ t: Double) -> CGPoint {
        let away = mix(hover, CGPoint(x: hover.x + 16, y: 27), bump(t, 1.1, 2.4)), k = ramp(t, 2.6, 3.4) - ramp(t, 4.8, 5.8)
        let p = mix(away, seat, k)
        return CGPoint(x: p.x, y: p.y + 1.5 * shiver(t) * (1 - k))
    }
    // Act 2: the tongue shoots out, and the firefly loops around the frog.
    func loop(_ t: Double) -> CGPoint {
        let a = ramp(t, 1.4, 4.4) * 2 * .pi, middle = CGPoint(x: home.x, y: 14)
        return CGPoint(x: middle.x + (hover.x - middle.x) * cos(a), y: middle.y + 3 * cos(a) + 11 * sin(a) * (sin(a) > 0 ? 1 : 0.35) + 1.5 * shiver(t))
    }
    return Burst(size: size, seconds: seconds, every: 30, still: [pond], acts: [
        [
            .init(layer: frog, key: "path") { body(bump($0, 0.9, 2.3), 0.7 * (ramp($0, 3.4, 3.7) - ramp($0, 4.8, 5.4))) },
            .init(layer: frog, key: "position") { NSValue(point: leap($0)) },
            .init(layer: tongue, key: "path") { _ in lick(mouth, mouth) },
            .init(layer: tongue, key: "opacity") { _ in 0 },
            .init(layer: fly, key: "path") { spark(dodge($0)) },
        ],
        [
            .init(layer: frog, key: "path") { body(0, 0.7 * bump($0, 1.6, 4.2)) },
            .init(layer: frog, key: "position") { _ in NSValue(point: home) },
            .init(layer: tongue, key: "path") { lick(mouth, mix(mouth, hover, bump($0, 1.2, 1.9))) },
            .init(layer: tongue, key: "opacity") { $0 > 1.2 && $0 < 1.9 ? 1 : 0 },
            .init(layer: fly, key: "path") { spark(loop($0)) },
        ],
    ])
}
