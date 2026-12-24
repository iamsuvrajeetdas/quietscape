import AppKit

/// Shows one theme: ground, animation, top bar scene. One timer drives all of it.
final class SceneView: NSView {
    private let animation: Moving, bar: Burst?
    private var timer: Timer?

    /// `strip` is the free part of the menu bar, or nil when there is none, as in the screen saver.
    init(theme: Theme, size: CGSize, scale: CGFloat, strip: CGRect? = nil) {
        animation = theme.animation(size)
        let k = min(1, (strip?.height ?? 33) / 33) // Macs without a notch have a lower menu bar, so the scene shrinks to fit
        bar = strip.map { theme.bar(CGSize(width: $0.width / k, height: $0.height / k), scale * k) }
        super.init(frame: CGRect(origin: .zero, size: size))
        let root = CALayer()
        root.backgroundColor = theme.ground
        root.isOpaque = true
        layer = root
        wantsLayer = true
        root.addSublayer(animation.layer)
        if let bar, let strip {
            bar.layer.anchorPoint = .zero
            bar.layer.position = strip.origin
            bar.layer.setAffineTransform(CGAffineTransform(scaleX: k, y: k))
            root.addSublayer(bar.layer)
        }
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    var running: Bool {
        get { timer != nil }
        set {
            guard newValue != running else { return }
            timer?.invalidate()
            timer = nil
            guard newValue else { bar?.stop(); return }
            let pace = animation.pace
            let t = Timer(timeInterval: 0.1 * Double(pace), repeats: true) { [weak self] _ in for _ in 0..<pace { self?.tick() } }
            t.tolerance = 0.03 // lets macOS group our wake-ups with others
            RunLoop.main.add(t, forMode: .common)
            timer = t
        }
    }

    func tick() {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        animation.tick()
        bar?.tick()
        CATransaction.commit()
    }

    var inStep: Bool { animation.inStep }
}
