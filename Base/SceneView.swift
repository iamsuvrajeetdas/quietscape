import AppKit

/// Shows one theme: ground, animation, character, top bar scene. One timer drives all of it.
final class SceneView: NSView {
    private let animation: Moving, mascot: Mascot?, bar: Burst?
    private let figure = CALayer()
    private let poses: [CGImage]
    private let foot: CGFloat
    private var pose = -1, ticks = 0
    private var timer: Timer?

    /// `strip` is the free part of the menu bar, or nil when there is none, as in the screen saver.
    init(theme: Theme, size: CGSize, scale: CGFloat, dock: CGFloat = 0, strip: CGRect? = nil) {
        let stage = theme.stage(size, scale: scale, dock: dock)
        animation = theme.animation(stage)
        mascot = theme.mascot
        poses = theme.mascot?.poses(stage.scale) ?? []
        foot = CGFloat(stage.stand) * cell
        let k = min(1, (strip?.height ?? 33) / 33) // Macs without a notch have a lower menu bar, so the scene shrinks to fit
        bar = strip.map { theme.bar(CGSize(width: $0.width / k, height: $0.height / k), stage.scale * k) }
        super.init(frame: CGRect(origin: .zero, size: stage.size))
        let root = CALayer()
        root.backgroundColor = theme.ground
        root.isOpaque = true
        layer = root
        wantsLayer = true
        root.addSublayer(animation.layer)
        if let mascot {
            figure.anchorPoint = .zero
            figure.contentsScale = stage.scale
            figure.bounds.size = mascot.size
            root.addSublayer(figure)
            placeMascot()
        }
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
            let pace = mascot == nil ? animation.pace : 1
            let t = Timer(timeInterval: 0.1 * Double(pace), repeats: true) { [weak self] _ in for _ in 0..<pace { self?.tick() } }
            t.tolerance = 0.03 // lets macOS group our wake-ups with others
            RunLoop.main.add(t, forMode: .common)
            timer = t
        }
    }

    func tick() {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        ticks += 1
        animation.tick()
        placeMascot()
        bar?.tick()
        CATransaction.commit()
    }

    private func placeMascot() {
        guard let mascot else { return }
        let next = mascot.pose(ticks), spot = CGPoint(x: (foot - mascot.foot).rounded(), y: animation.ground.rounded())
        if next != pose { pose = next; figure.contents = poses[next] }
        if spot != figure.position { figure.position = spot }
    }

    var inStep: Bool { animation.inStep }
    var mascotFrame: CGRect { figure.frame }
}
