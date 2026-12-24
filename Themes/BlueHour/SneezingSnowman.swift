import AppKit

/// A snowman sneezes and loses his nose. The spruce throws it back. Next time it is his hat.
func sneezingSnowman(_ size: CGSize, _ scale: CGFloat) -> Burst {
    let man = CGPoint(x: size.width * 0.28, y: 1.5), top = CGPoint(x: size.width * 0.70, y: 27), seconds = 6.5
    let body = pen(chalk, scale), hat = pen(rgb(140, 180, 215), scale), nose = pen(rgb(244, 158, 76), scale, width: 2)
    let tree = pen(rgb(130, 190, 160), scale), crumbs = pen(chalk, scale)

    /// How far the head is thrown back (below 0) or forward, with one sneeze at 1.5 seconds.
    func nod(_ t: Double) -> CGFloat { -3 * ramp(t, 0.4, 1.4) + 6.5 * ramp(t, 1.42, 1.58) - 3.5 * ramp(t, 1.8, 2.4) }
    func head(_ t: Double) -> CGPoint { CGPoint(x: man.x + nod(t), y: man.y + 19.5 - abs(nod(t)) * 0.25) }
    func snowman(_ t: Double) -> CGPath {
        let p = CGMutablePath(), h = head(t), big = 7.5 + 0.7 * ramp(t, 0.4, 1.4) - 0.7 * ramp(t, 1.42, 1.6) // takes a deep breath
        p.addEllipse(in: CGRect(x: man.x - big, y: man.y, width: 2 * big, height: 14))
        p.addEllipse(in: CGRect(x: h.x - 4.6, y: h.y - 4.6, width: 9.2, height: 9.2))
        let shut = t > 0.9 && t < 2 || t > 5.2 && t < 5.35
        p.move(to: CGPoint(x: h.x + 0.6, y: h.y + 1.4)); p.addLine(to: CGPoint(x: h.x + (shut ? 2.2 : 0.7), y: h.y + (shut ? 1.4 : 1.8)))
        let lift = 5 * ramp(t, 0.6, 1.4) - 5 * ramp(t, 1.9, 2.6)
        p.move(to: CGPoint(x: man.x - 6, y: man.y + 9)); p.addLine(to: CGPoint(x: man.x - 13, y: man.y + 11 + lift))
        p.move(to: CGPoint(x: man.x + 6, y: man.y + 9)); p.addLine(to: CGPoint(x: man.x + 13, y: man.y + 11 + lift))
        return p
    }
    /// One jump from `a` to `b`, `high` points over the straight line.
    func arc(_ a: CGPoint, _ b: CGPoint, _ high: CGFloat, _ k: Double) -> CGPoint { CGPoint(x: a.x + (b.x - a.x) * k, y: a.y + (b.y - a.y) * k + high * 4 * k * (1 - k)) }
    func turned(_ points: [(CGFloat, CGFloat)], _ at: CGPoint, _ angle: CGFloat) -> CGPath {
        let p = CGMutablePath()
        p.addLines(between: points.map { CGPoint(x: at.x + $0.0 * cos(angle) - $0.1 * sin(angle), y: at.y + $0.0 * sin(angle) + $0.1 * cos(angle)) })
        return p
    }
    func carrot(_ at: CGPoint, _ angle: CGFloat) -> CGPath { turned([(0, 1), (5.5, 0), (0, -1)], at, angle) }
    func cap(_ at: CGPoint, _ angle: CGFloat) -> CGPath { turned([(-5, 0), (5, 0), (3, 0), (3, 5), (-3, 5), (-3, 0)], at, angle) }
    func face(_ t: Double) -> CGPoint { CGPoint(x: head(t).x + 4.6, y: head(t).y) }
    func crown(_ t: Double) -> CGPoint { CGPoint(x: head(t).x - 0.4, y: head(t).y + 4.4) }
    func spruce(_ sway: CGFloat) -> CGPath {
        let p = CGMutablePath()
        func at(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: top.x + x + sway * (y / 25) * (y / 25), y: y) }
        p.addLines(between: [at(-2, 1.5), at(-2, 5), at(-11, 5), at(-4.5, 12), at(-8, 12), at(-3, 18.5), at(-5.5, 18.5), at(0, 26), at(5.5, 18.5), at(3, 18.5), at(8, 12), at(4.5, 12), at(11, 5), at(2, 5), at(2, 1.5)])
        return p
    }
    func swing(_ t: Double, _ hit: Double) -> CGFloat { t < hit ? 0 : 5 * sin((t - hit) * 9) * exp(-(t - hit) * 1.9) * (1 - ramp(t, seconds - 1, seconds)) }
    /// Snow that drops from the branches when the tree is hit.
    func falling(_ t: Double, _ hit: Double) -> CGPath {
        let p = CGMutablePath()
        for (i, x) in ([-8, -3, 4, 9] as [CGFloat]).enumerated() {
            let k = (t - hit - Double(i) * 0.08) / 0.7
            if k > 0, k < 1 { p.addEllipse(in: CGRect(x: top.x + x, y: 14 - 12 * k * k, width: 0.6, height: 0.6)) }
        }
        return p
    }
    let bark = CGPoint(x: top.x - 7, y: 15)
    return Burst(size: size, seconds: seconds, every: 30, acts: [
        [
            .init(layer: body, key: "path") { snowman($0) },
            .init(layer: hat, key: "path") { cap(crown($0), -0.1 * nod($0) / 3) },
            .init(layer: nose, key: "path") { t in
                if t < 1.5 { return carrot(face(t), 0) }
                if t < 2.3 { return carrot(arc(face(1.5), bark, 5, (t - 1.5) / 0.8), 0) }
                if t < 3.5 { return carrot(arc(bark, face(3.5), 9, (t - 2.3) / 1.2), 2 * .pi * (t - 2.3) / 1.2) } // tumbles home
                return carrot(CGPoint(x: face(t).x - 1.2 * bump(t, 3.5, 3.9), y: face(t).y), 0)
            },
            .init(layer: tree, key: "path") { spruce(swing($0, 2.3)) },
            .init(layer: crumbs, key: "path") { falling($0, 2.35) },
        ],
        [
            .init(layer: body, key: "path") { snowman($0) },
            .init(layer: hat, key: "path") { t in
                if t < 1.5 { return cap(crown(t), -0.1 * nod(t) / 3) }
                if t < 2.7 { return cap(arc(crown(1.5), CGPoint(x: top.x, y: 25), 3, (t - 1.5) / 1.2), -2 * .pi * (t - 1.5) / 1.2) }
                if t < 4 { return cap(CGPoint(x: top.x + swing(t, 2.7), y: 25), -0.04 * swing(t, 2.7)) }
                if t < 5.1 { return cap(arc(CGPoint(x: top.x + swing(4, 2.7), y: 25), crown(5.1), 3, (t - 4) / 1.1), 2 * .pi * (t - 4) / 1.1) }
                return cap(CGPoint(x: crown(t).x, y: crown(t).y - 1.5 * bump(t, 5.1, 5.5)), 0)
            },
            .init(layer: nose, key: "path") { carrot(face($0), 0) },
            .init(layer: tree, key: "path") { spruce(swing($0, 2.7) - 5 * bump($0, 3.6, 4.4)) },
            .init(layer: crumbs, key: "path") { falling($0, 2.75) },
        ],
    ])
}
