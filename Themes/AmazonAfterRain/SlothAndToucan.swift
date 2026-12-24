import AppKit

/// A sloth reaches for a berry, very slowly, and a toucan takes it first. Next time the toucan brings one back.
func slothAndToucan(_ size: CGSize, _ scale: CGFloat) -> Burst {
    let home = CGPoint(x: size.width * 0.34, y: 27), twig = CGPoint(x: home.x + 25, y: 27), seconds = 7.0
    let sloth = pen(chalk, scale), arm = pen(chalk, scale), berry = pen(accent, scale, width: 2), bird = pen(rgb(255, 200, 110), scale), branch = pen(rgb(130, 190, 140), scale)

    let wood = CGMutablePath()
    wood.move(to: CGPoint(x: home.x - 34, y: 26)); wood.addQuadCurve(to: CGPoint(x: home.x + 46, y: 28), control: CGPoint(x: home.x, y: 28))
    for x in [-26, 38] as [CGFloat] { wood.move(to: CGPoint(x: home.x + x, y: 27)); wood.addQuadCurve(to: CGPoint(x: home.x + x + 6, y: 22), control: CGPoint(x: home.x + x + 6, y: 27)) }
    wood.move(to: CGPoint(x: twig.x, y: 27)); wood.addLine(to: CGPoint(x: twig.x, y: 22)) // the stalk
    branch.path = wood

    func hang(_ look: CGFloat) -> CGPath {
        let p = CGMutablePath(), x = home.x
        p.move(to: CGPoint(x: x - 13, y: 27)); p.addQuadCurve(to: CGPoint(x: x - 9, y: 16), control: CGPoint(x: x - 14, y: 20)) // back leg
        p.addCurve(to: CGPoint(x: x + 6, y: 15), control1: CGPoint(x: x - 6, y: 9), control2: CGPoint(x: x + 2, y: 9))              // back
        p.move(to: CGPoint(x: x - 7, y: 18)); p.addQuadCurve(to: CGPoint(x: x + 3, y: 19), control: CGPoint(x: x - 2, y: 15))        // belly
        p.addQuadCurve(to: CGPoint(x: x + 2, y: 27), control: CGPoint(x: x + 4, y: 23))                                              // front leg
        p.addEllipse(in: CGRect(x: x + 5, y: 11 + look, width: 9, height: 8))
        for e in [7.6, 10.8] as [CGFloat] { p.move(to: CGPoint(x: x + e, y: 15.6 + look)); p.addLine(to: CGPoint(x: x + e + 0.4, y: 15.2 + look)) }
        return p
    }
    func reach(_ k: Double) -> CGPath { // the free arm: hanging down at 0, at the berry at 1
        let p = CGMutablePath(), hand = CGPoint(x: home.x + 4 + 19 * k, y: 4 + 14 * k)
        p.move(to: CGPoint(x: home.x + 3, y: 13)); p.addQuadCurve(to: hand, control: CGPoint(x: home.x + 4 + 12 * k, y: 9 + 1 * k))
        return p
    }
    func mix(_ a: CGPoint, _ b: CGPoint, _ k: Double) -> CGPoint { CGPoint(x: a.x + (b.x - a.x) * k, y: a.y + (b.y - a.y) * k) }
    func toucan(_ t: Double, _ p: CGPoint, _ way: CGFloat) -> CGPath {
        let s = CGMutablePath(), flap = 5 * sin(t * 4 * .pi)
        s.move(to: CGPoint(x: p.x - 9 * way, y: p.y - 1)); s.addQuadCurve(to: CGPoint(x: p.x + 3 * way, y: p.y + 1), control: CGPoint(x: p.x - 3 * way, y: p.y - 4))
        s.addEllipse(in: CGRect(x: p.x + 3 * way - 2, y: p.y, width: 4, height: 4))
        s.move(to: CGPoint(x: p.x + 5 * way, y: p.y + 3.4)); s.addQuadCurve(to: CGPoint(x: p.x + 12 * way, y: p.y), control: CGPoint(x: p.x + 11 * way, y: p.y + 4)) // beak
        s.addLine(to: CGPoint(x: p.x + 5 * way, y: p.y + 0.8))
        s.move(to: CGPoint(x: p.x - 1 * way, y: p.y)); s.addLine(to: CGPoint(x: p.x - 6 * way, y: p.y + flap)) // wing
        return s
    }
    func ball(_ p: CGPoint, _ r: Double) -> CGPath { CGPath(ellipseIn: CGRect(x: p.x - r, y: p.y - r, width: 2 * r, height: 2 * r), transform: nil) }

    let ripe = CGPoint(x: twig.x, y: 19), right = CGPoint(x: size.width + 20, y: 12), left = CGPoint(x: -20, y: 14)
    // Act 1: from the right, past the berry, and away to the left with it.
    func thief(_ t: Double) -> CGPoint { t < 3 ? mix(right, CGPoint(x: ripe.x + 12, y: ripe.y - 1), ramp(t, 1.6, 3)) : mix(CGPoint(x: ripe.x + 12, y: ripe.y - 1), CGPoint(x: left.x, y: 3), ramp(t, 3, 4.6)) }
    func stolen(_ t: Double) -> CGPath { t < 3 ? ball(ripe, 1.4) : t < 4.8 ? ball(CGPoint(x: thief(t).x - 12, y: thief(t).y), 1.4) : ball(ripe, 1.4 * ramp(t, 5.6, 6.8)) }
    // Act 2: the berry falls before the hand is there. The toucan brings one back and hands it over.
    let hand = CGPoint(x: home.x + 23, y: 18)
    func friend(_ t: Double) -> CGPoint { t < 3.4 ? mix(right, CGPoint(x: hand.x + 12, y: hand.y), ramp(t, 1.8, 3.4)) : mix(CGPoint(x: hand.x + 12, y: hand.y), CGPoint(x: right.x, y: 24), ramp(t, 3.8, 5)) }
    func gift(_ t: Double) -> CGPath {
        if t < 1.4 { return ball(CGPoint(x: ripe.x, y: ripe.y - 30 * ramp(t, 0.7, 1.7)), 1.4) }
        if t < 1.8 { return ball(CGPoint(x: ripe.x, y: -10), 1.4) }
        if t < 3.6 { return ball(CGPoint(x: friend(t).x - 12, y: friend(t).y), 1.4) }
        if t < 5.6 { return ball(mix(hand, CGPoint(x: home.x + 11, y: 13), ramp(t, 3.9, 5)), 1.4 * (1 - ramp(t, 4.9, 5.5))) }
        return ball(ripe, 1.4 * ramp(t, 5.8, 6.9))
    }
    return Burst(size: size, seconds: seconds, every: 30, still: [branch], acts: [
        [
            .init(layer: sloth, key: "path") { hang(1.5 * bump($0, 3, 5.6)) },
            .init(layer: arm, key: "path") { reach(0.92 * (ramp($0, 0.4, 3.4) - ramp($0, 4.4, 6.6))) },
            .init(layer: berry, key: "path") { stolen($0) },
            .init(layer: bird, key: "path") { toucan($0, thief($0), -1) },
        ],
        [
            .init(layer: sloth, key: "path") { hang(1.5 * bump($0, 3.2, 5.8)) },
            .init(layer: arm, key: "path") { reach(ramp($0, 0.4, 3.4) - 0.55 * ramp($0, 3.9, 5) - 0.45 * ramp($0, 5.4, 6.8)) },
            .init(layer: berry, key: "path") { gift($0) },
            .init(layer: bird, key: "path") { t in toucan(t, friend(t), 2 * ramp(t, 3.7, 4.1) - 1) },
        ],
    ])
}
