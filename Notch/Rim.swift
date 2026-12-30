import AppKit

/// The black shape around the notch and the line of light along its edge. It grows into the board and shrinks back.
/// Its window never takes a click. It only feels that the mouse comes near.
final class Rim: NSPanel {
    enum Size { case closed, saved, open }
    /// Free room around the shape, for the light.
    static let edge: CGFloat = 12
    /// How far below the notch it feels the mouse.
    static let near: CGFloat = 10
    /// The colors repeat after this many points, and slide this far at each step.
    private static let period: CGFloat = 420, step: CGFloat = 1.5

    var crossed: () -> Void { get { sense.crossed } set { sense.crossed = newValue } }
    /// The colors of the wallpaper, from left to right. After the last one comes the first again.
    var colors: [Int] = [] { didSet { if colors != oldValue { tint.contents = Self.blend(colors, tint.bounds.size) } } }
    /// The light moves only while someone can see it.
    var running = false {
        didSet {
            guard running != oldValue else { return }
            timer?.invalidate()
            timer = running ? .scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in self?.slide() } : nil
            timer?.tolerance = 0.03
        }
    }
    private(set) var size = Size.closed

    private final class Sense: NSView {
        var crossed: () -> Void = {}
        var zone = CGRect.zero { didSet { updateTrackingAreas() } }
        override func updateTrackingAreas() {
            super.updateTrackingAreas()
            trackingAreas.forEach(removeTrackingArea)
            addTrackingArea(NSTrackingArea(rect: zone, options: [.mouseEnteredAndExited, .activeAlways], owner: self))
        }
        override func mouseEntered(with e: NSEvent) { crossed() }
        override func mouseExited(with e: NSEvent) { crossed() }
    }
    private let sense = Sense(), all = CALayer(), light = CALayer(), tint = CALayer(), saved = CALayer(), back = CAShapeLayer(), fill = CAShapeLayer()
    /// Width and strength of each line, from the faint glow to the bright middle. Half of each lies under the black shape.
    private let lines = [(9, 0.07), (6.5, 0.12), (4.6, 0.5), (2.8, 0.75)].map { width, strength in
        let l = CAShapeLayer()
        (l.lineWidth, l.strokeColor, l.fillColor) = (width, CGColor(gray: 0, alpha: strength), nil)
        return l
    }
    private var timer: Timer?, slid: CGFloat = 0, notch = CGSize.zero

    init() {
        super.init(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        level = .statusBar
        collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenNone]
        backgroundColor = .clear
        isOpaque = false
        hasShadow = false
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        animationBehavior = .none
        ignoresMouseEvents = true
        let mask = CALayer()
        all.isGeometryFlipped = true // (0, 0) is the top left corner. macOS turns the layer of a view back, so this is one below it.
        sense.layer = CALayer()
        sense.wantsLayer = true
        sense.layer?.addSublayer(all)
        contentView = sense
        lines.forEach(mask.addSublayer)
        light.mask = mask
        light.addSublayer(tint)
        (back.lineWidth, back.strokeColor, back.fillColor) = (4.6, CGColor(gray: 0, alpha: 1), nil) // dark glass behind the light
        saved.opacity = 0
        for l in [back, light, fill, saved] { all.addSublayer(l) }
    }

    /// Lays itself around the notch.
    func place(_ p: Place) {
        notch = p.notch.size
        let w = Board.size.width + 2 * Self.edge, h = Board.size.height + Self.edge
        setFrame(CGRect(x: p.notch.midX - w / 2, y: p.notch.maxY - h, width: w, height: h), display: false)
        sense.zone = sense.convert(convertFromScreen(p.near), from: nil)
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        all.frame = CGRect(x: 0, y: 0, width: w, height: h)
        light.frame = all.bounds
        tint.bounds.size = CGSize(width: w + Self.period, height: h)
        tint.anchorPoint = .zero
        tint.contents = Self.blend(colors, tint.bounds.size)
        saved.contentsScale = 2
        CATransaction.commit()
        size = .closed
        shape(animated: false)
    }

    /// Where the black shape really is on the screen. For the live test.
    var shapeOnScreen: CGRect { convertToScreen(fill.convert(fill.path!.boundingBox, to: sense.layer)) }

    func show(_ s: Size, animated: Bool = true) {
        guard s != size else { return }
        size = s
        shape(animated: animated && !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion)
    }

    /// A short message with the new screenshot, while the board is closed.
    func say(_ words: String, _ picture: CGImage?) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        let s = Board.saved
        saved.frame = CGRect(x: (frame.width - s.width) / 2, y: 0, width: s.width, height: s.height)
        saved.contents = Pen.picture(s, scale: 2) { $0.saved(words, picture) }
        CATransaction.commit()
        show(.saved)
    }

    private func shape(animated: Bool) {
        let to: CGSize, corner: CGFloat
        switch size { // a small corner when closed, or the light would hide behind the real notch
        case .closed: (to, corner) = (notch, 9)
        case .saved: (to, corner) = (Board.saved, 18)
        case .open: (to, corner) = (Board.size, 22)
        }
        let path = Self.outline(to, corner: corner, middle: frame.width / 2)
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        for l in lines + [back, fill] {
            if animated {
                let a = CABasicAnimation(keyPath: "path")
                a.fromValue = l.presentation()?.path ?? l.path
                a.duration = size == .closed ? 0.28 : 0.4
                a.timingFunction = CAMediaTimingFunction(controlPoints: 0.2, 0.9, 0.3, 1) // fast, then soft, no bounce
                l.add(a, forKey: "path")
            } else { l.removeAllAnimations() }
            l.path = path
        }
        let seen: Float = size == .saved ? 1 : 0
        if animated, seen == 1 {
            let a = CABasicAnimation(keyPath: "opacity")
            (a.fromValue, a.duration, a.beginTime, a.fillMode) = (0, 0.2, CACurrentMediaTime() + 0.15, .backwards)
            saved.add(a, forKey: "opacity")
        }
        saved.opacity = seen
        if seen == 0 { saved.contents = nil }
        CATransaction.commit()
    }

    /// Down one side of the shape, along the bottom and up the other. Always the same pieces, so one size can turn into another.
    static func outline(_ s: CGSize, corner r: CGFloat, middle: CGFloat) -> CGPath {
        let p = CGMutablePath(), l = middle - s.width / 2, e = middle + s.width / 2, h = s.height
        p.move(to: CGPoint(x: l, y: -6))
        p.addLine(to: CGPoint(x: l, y: h - r))
        p.addQuadCurve(to: CGPoint(x: l + r, y: h), control: CGPoint(x: l, y: h))
        p.addLine(to: CGPoint(x: e - r, y: h))
        p.addQuadCurve(to: CGPoint(x: e, y: h - r), control: CGPoint(x: e, y: h))
        p.addLine(to: CGPoint(x: e, y: -6))
        return p
    }

    private func slide() {
        slid = (slid + Self.step).truncatingRemainder(dividingBy: Self.period)
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        tint.position.x = -slid
        CATransaction.commit()
    }

    /// The colors melting into each other, a little aslant so the sides of the shape get more than one.
    static func blend(_ colors: [Int], _ size: CGSize) -> CGImage? {
        guard !colors.isEmpty, size.width > 0 else { return nil }
        let k: CGFloat = 4, w = Int(size.width / k), h = Int(size.height / k) // it is soft, so a small picture is enough
        guard let g = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue), let p = g.data?.assumingMemoryBound(to: UInt8.self) else { return nil }
        for y in 0..<h { for x in 0..<w {
            let t = ((CGFloat(x) + CGFloat(y) * 0.6) * k / period).truncatingRemainder(dividingBy: 1) * CGFloat(colors.count)
            let i = Int(t), f = t - CGFloat(i), s = f * f * (3 - 2 * f), a = colors[i % colors.count], b = colors[(i + 1) % colors.count]
            for c in 0..<3 {
                let shift = 16 - 8 * c, from = CGFloat(a >> shift & 255), to = CGFloat(b >> shift & 255)
                p[(y * w + x) * 4 + c] = UInt8((from * from + (to * to - from * from) * s).squareRoot()) // squared, or the middle turns muddy
            }
        } }
        return g.makeImage()
    }
}
