import AppKit

/// One stick figure at one moment. Angles are in radians; an arm at 0 hangs down and swings backwards as it goes negative.
struct Figure {
    var x: CGFloat, facing: CGFloat
    var crouch: CGFloat = 0, lean: CGFloat = 0, jump: CGFloat = 0
    var arm: CGFloat = 0.35, otherArm: CGFloat = -0.3

    private var hip: CGPoint { CGPoint(x: x - facing * crouch * 2, y: 2.5 + jump + 8 * (1 - 0.55 * crouch)) }
    private func along(_ d: CGFloat) -> CGPoint { // a point up the back
        CGPoint(x: hip.x + facing * sin(lean + crouch * 0.5) * d, y: hip.y + cos(lean + crouch * 0.5) * d)
    }
    var head: CGPoint { along(11.6) }
    private func reach(_ a: CGFloat, _ d: CGFloat) -> CGPoint {
        let s = along(6.8)
        return CGPoint(x: s.x + facing * sin(a) * d, y: s.y - cos(a) * d)
    }
    var hand: CGPoint { reach(arm, 7.5) }

    var body: CGPath {
        let p = CGMutablePath()
        for side in [-1, 1] as [CGFloat] {
            let foot = CGPoint(x: x + side * 3, y: 2.5 + jump * (side > 0 ? 1 : 0.8))
            p.move(to: foot)
            p.addLine(to: CGPoint(x: (foot.x + hip.x) / 2 + facing * (0.8 + crouch * 3), y: (foot.y + hip.y) / 2))
            p.addLine(to: hip)
        }
        p.addLine(to: along(8))
        p.move(to: along(6.8)); p.addLine(to: hand)
        p.move(to: along(6.8)); p.addLine(to: reach(otherArm, 6.5))
        p.addEllipse(in: CGRect(x: head.x - 3.3, y: head.y - 3.3, width: 6.6, height: 6.6))
        return p
    }

    /// The scarf's tail trails behind and flaps with `wind`.
    func scarf(_ wind: CGFloat) -> CGPath {
        let n = along(7.9), p = CGMutablePath()
        p.move(to: CGPoint(x: n.x + facing * 1.6, y: n.y))
        p.addLine(to: CGPoint(x: n.x - facing * 1.6, y: n.y))
        p.addQuadCurve(to: CGPoint(x: n.x - facing * 6.5, y: n.y - 2.5 + wind * 2.2), control: CGPoint(x: n.x - facing * 4, y: n.y + 0.5 + wind))
        return p
    }
}
