import AppKit

/// A man pulls the switch of a string of lights and jumps for joy, and they go out when he lands. The next time they only come on behind his back.
func lightsBehindHim(_ size: CGSize, _ scale: CGFloat) -> Burst {
    let home = size.width * 0.80, seconds = 7.5, count = 11
    let wire = pen(chalk, scale), cord = pen(chalk, scale, width: 1), man = pen(chalk, scale), off = pen(rgb(120, 122, 134), scale, width: 1)
    let gold = pen(rgb(255, 208, 116), scale), red = pen(accent, scale)
    for l in [gold, red] { l.fillColor = l.strokeColor; l.lineWidth = 0 }
    let a = CGPoint(x: 6, y: 28), b = CGPoint(x: home - 9, y: 28)
    func hang(_ u: CGFloat) -> CGPoint { CGPoint(x: a.x + (b.x - a.x) * u, y: a.y - 34 * u * (1 - u)) }
    let line = CGMutablePath(), glass = CGMutablePath()
    line.move(to: a); for i in 1...30 { line.addLine(to: hang(CGFloat(i) / 30)) }
    wire.path = line
    func bulb(_ i: Int, _ r: CGFloat) -> CGRect { let q = hang((CGFloat(i) + 0.5) / CGFloat(count)); return CGRect(x: q.x - r, y: q.y - 3.4 - r, width: 2 * r, height: 2 * r) }
    for i in 0..<count { glass.addEllipse(in: bulb(i, 1.7)) }
    off.path = glass
    /// Every second bulb, as large as it is bright, so all moments have the same number of points.
    func shining(_ odd: Int, _ on: (Int) -> Double) -> CGPath {
        let p = CGMutablePath()
        for i in stride(from: odd, to: count, by: 2) { p.addEllipse(in: bulb(i, max(0.01, 2 * on(i)))) }
        return p
    }
    func pulled(_ down: CGFloat) -> CGPath { let p = CGMutablePath(); p.move(to: b); p.addLine(to: CGPoint(x: b.x, y: 17.5 - down)); return p }

    // Act 1: they light up one after the other, he jumps twice, and the second landing is too much.
    func tug(_ t: Double) -> Double { bump(t, 0.6, 1.2) }
    func proud(_ i: Int, _ t: Double) -> Double { let start = 1.0 + 0.12 * Double(count - 1 - i); return ramp(t, start, start + 0.15) - ramp(t, 4.55, 4.65) }
    func jumper(_ t: Double) -> Figure {
        let joy = ramp(t, 2.4, 2.7) - ramp(t, 4.5, 4.8), sad = ramp(t, 4.8, 5.3) - ramp(t, 6.4, 7.2)
        var f = Figure(x: home, facing: -1)
        f.jump = 5 * (bump(t, 2.8, 3.5) + bump(t, 3.8, 4.5))
        f.crouch = 0.4 * (tug(t) + bump(t, 2.55, 2.85) + bump(t, 3.45, 3.85) + bump(t, 4.45, 4.9))
        f.arm = 2.0 - 0.4 * tug(t) + 0.3 * joy - 1.7 * sad; f.otherArm = -0.3 - 2.0 * joy
        f.lean = 0.35 * sad
        return f
    }

    // Act 2: three tugs and nothing. He turns away, they come on, he looks back, and they are off.
    func tugs(_ t: Double) -> Double { bump(t, 0.5, 1.0) + bump(t, 1.1, 1.6) + 1.3 * bump(t, 1.7, 2.3) }
    func shy(_ i: Int, _ t: Double) -> Double { ramp(t, 3.7, 3.85) - ramp(t, 5.0, 5.1) }
    func walker(_ t: Double) -> Figure {
        let away = ramp(t, 2.5, 3.5) - ramp(t, 5.7, 6.8), turned = ramp(t, 2.4, 2.7) - ramp(t, 4.85, 5.05)
        var f = Figure(x: home + 16 * away, facing: -1 + 2 * turned)
        f.crouch = 0.4 * tugs(t)
        f.arm = 2.0 - 0.4 * tugs(t) - 1.7 * (ramp(t, 2.3, 2.6) - ramp(t, 6.6, 7.2)); f.otherArm = -0.3
        f.lean = 0.25 * turned
        f.jump = 1.5 * bump(t, 5.05, 5.35)
        return f
    }

    return Burst(size: size, seconds: seconds, every: 30, still: [wire, off], acts: [
        [
            .init(layer: gold, key: "path") { t in shining(0) { proud($0, t) } },
            .init(layer: red, key: "path") { t in shining(1) { proud($0, t) } },
            .init(layer: cord, key: "path") { pulled(4 * tug($0)) },
            .init(layer: man, key: "path") { jumper($0).body },
        ],
        [
            .init(layer: gold, key: "path") { t in shining(0) { shy($0, t) } },
            .init(layer: red, key: "path") { t in shining(1) { shy($0, t) } },
            .init(layer: cord, key: "path") { pulled(4 * tugs($0)) },
            .init(layer: man, key: "path") { walker($0).body },
        ],
    ])
}
