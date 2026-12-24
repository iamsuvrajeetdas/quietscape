import AppKit

/// A man pulls a camel that does not want to go. He falls over. Next time the camel borrows his turban.
func stubbornCamel(_ size: CGSize, _ scale: CGFloat) -> Burst {
    let x = size.width * 0.30, spot = size.width * 0.66, seconds = 7.0
    let camel = pen(rgb(226, 184, 128), scale), rope = pen(chalk, scale, width: 1), man = pen(chalk, scale), turban = pen(rgb(228, 92, 78), scale, width: 2)

    /// `reach` moves the head forward, `dip` lowers it.
    func muzzle(_ reach: CGFloat, _ dip: CGFloat) -> CGPoint { CGPoint(x: x + 27 + reach, y: 24.5 - dip) }
    func animal(_ reach: CGFloat, _ dip: CGFloat, _ chew: CGFloat) -> CGPath {
        let p = CGMutablePath(), m = muzzle(reach, dip)
        func at(_ dx: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x + dx, y: y) }
        p.move(to: at(-19, 10)); p.addQuadCurve(to: at(-16, 16), control: at(-20, 15)) // tail and rump
        p.addCurve(to: at(-3, 24), control1: at(-11, 17), control2: at(-9, 24))        // hump
        p.addCurve(to: at(8, 15.5), control1: at(2, 24), control2: at(3, 16))
        p.addCurve(to: CGPoint(x: m.x - 5, y: m.y + 1.6), control1: at(15 + reach * 0.4, 14), control2: CGPoint(x: m.x - 8, y: m.y - 9)) // neck
        p.addLine(to: CGPoint(x: m.x - 4.4, y: m.y + 3.4)); p.addLine(to: CGPoint(x: m.x - 3, y: m.y + 2)) // ear
        p.addLine(to: CGPoint(x: m.x, y: m.y + 0.4)); p.addLine(to: CGPoint(x: m.x - 0.4 + chew, y: m.y - 1.6)); p.addLine(to: CGPoint(x: m.x - 4, y: m.y - 1.8))
        p.addCurve(to: at(9, 9.5), control1: CGPoint(x: m.x - 6, y: m.y - 11), control2: at(16, 9))
        p.addQuadCurve(to: at(-15, 10), control: at(-3, 7.5)) // belly
        for (hip, foot) in [(-14, -16), (-11, -9), (4, 3), (8, 9)] as [(CGFloat, CGFloat)] { p.move(to: at(hip, 9.5)); p.addLine(to: at((hip + foot) / 2 + 0.8, 5.5)); p.addLine(to: at(foot, 1.5)) }
        return p
    }
    func string(_ a: CGPoint, _ b: CGPoint, _ slack: CGFloat) -> CGPath {
        let p = CGMutablePath()
        p.move(to: a); p.addQuadCurve(to: b, control: CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2 - 2 * slack))
        return p
    }
    func wrap(_ at: CGPoint, _ tilt: CGFloat) -> CGPath {
        let p = CGMutablePath()
        for (y, half) in [(0.0, 3.4), (1.9, 2.4)] as [(CGFloat, CGFloat)] { p.move(to: CGPoint(x: at.x - half, y: at.y + y - tilt * half)); p.addLine(to: CGPoint(x: at.x + half, y: at.y + y + tilt * half)) }
        return p
    }
    func onHead(_ f: Figure) -> CGPoint { CGPoint(x: f.head.x, y: f.head.y + 2.8) }

    // Act 1: three pulls, each one harder. Then the camel pulls once.
    func pull(_ t: Double) -> Double { 0.5 * bump(t, 0.5, 1.4) + 0.75 * bump(t, 1.4, 2.4) + bump(t, 2.4, 3.5) }
    func tug(_ t: Double) -> Double { bump(t, 3.2, 4) }
    func puller(_ t: Double) -> Figure {
        let down = ramp(t, 3.4, 3.8) - ramp(t, 5.2, 6.2) // flat on his seat
        var f = Figure(x: spot + 2 * pull(t) - 9 * ramp(t, 3.3, 3.7) + 9 * ramp(t, 5.2, 6.6), facing: -1)
        f.arm = 1.45 + 0.5 * down; f.otherArm = 1.25 - 1.9 * down
        f.lean = -0.55 * pull(t) + 0.45 * tug(t) - 0.35 * down
        f.crouch = 0.35 * pull(t) + 1.25 * down
        return f
    }
    func head1(_ t: Double) -> (CGFloat, CGFloat) { (4 * pull(t) - 5 * tug(t), 2.5 * pull(t) - 1.5 * tug(t)) }
    // Act 2: the camel bends over him and lifts his turban. He jumps for it, and gets it back.
    let near = spot - x - 40, stretch: CGFloat = 14 // he walks up to it, so the head only has to reach a little
    func taken(_ t: Double) -> Double { ramp(t, 1, 1.7) - ramp(t, 1.8, 2.4) + ramp(t, 4.7, 5.3) - ramp(t, 5.4, 6.2) }
    func jumper(_ t: Double) -> Figure {
        var f = Figure(x: spot - near * ramp(t, 0.2, 1.1) + near * ramp(t, 5.7, 6.8), facing: -1)
        let up = ramp(t, 2.5, 2.8) - ramp(t, 4.5, 4.8)
        f.arm = 1.45 + 0.9 * up; f.otherArm = 1.25 + 0.8 * up
        f.jump = 5 * (bump(t, 2.8, 3.3) + bump(t, 3.4, 3.9) + bump(t, 4, 4.5))
        return f
    }
    func bend(_ t: Double) -> (CGFloat, CGFloat) { (stretch * taken(t), 1.5 * taken(t) - 1.5 * (ramp(t, 2, 2.5) - ramp(t, 4.5, 5))) }
    func cloth(_ t: Double) -> CGPath {
        if t < 1.7 || t > 5.35 { return wrap(onHead(jumper(t)), 0) }
        let m = muzzle(bend(t).0, bend(t).1)
        return wrap(CGPoint(x: m.x, y: m.y - 2.5), 0.25 * sin(t * 9) * (ramp(t, 2, 2.4) - ramp(t, 4.6, 5)))
    }
    func chew(_ t: Double) -> CGFloat { 0.8 * sin(t * 8) * (ramp(t, 4, 4.3) - ramp(t, 5.6, 6)) }

    return Burst(size: size, seconds: seconds, every: 30, acts: [
        [
            .init(layer: camel, key: "path") { animal(head1($0).0, head1($0).1, chew($0)) },
            .init(layer: man, key: "path") { puller($0).body },
            .init(layer: turban, key: "path") { wrap(onHead(puller($0)), 0.4 * puller($0).lean) },
            .init(layer: rope, key: "path") { string(muzzle(head1($0).0, head1($0).1), puller($0).hand, 4 * (1 - min(1, pull($0) + tug($0)))) },
        ],
        [
            .init(layer: camel, key: "path") { animal(bend($0).0, bend($0).1, 0) },
            .init(layer: man, key: "path") { jumper($0).body },
            .init(layer: turban, key: "path") { cloth($0) },
            .init(layer: rope, key: "path") { string(muzzle(bend($0).0, bend($0).1), jumper($0).hand, 4) },
        ],
    ])
}
