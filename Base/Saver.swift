import ScreenSaver

/// The chosen theme as a macOS screen saver. It looks up the choice each time it starts.
@objc(QuietscapeSaver) final class QuietscapeSaver: ScreenSaverView {
    private var scene: SceneView? {
        didSet { QuietscapeSaver.playing += (scene == nil ? 0 : 1) - (oldValue == nil ? 0 : 1) }
    }
    private var left = false // the end has come, so nothing may start again by itself
    private static var playing = 0 // one helper can serve several displays
    private static var shown = false // the real screen saver is on, not only prepared
    deinit { if scene != nil { QuietscapeSaver.playing -= 1 } }

    override init?(frame: NSRect, isPreview: Bool) {
        super.init(frame: frame, isPreview: isPreview)
        animationTimeInterval = 3600 // SceneView has its own timer. This one would wake the Mac 30 times a second for nothing.
        // macOS can leave a finished screen saver running unseen, so listen for the end ourselves.
        let nc = DistributedNotificationCenter.default()
        nc.addObserver(self, selector: #selector(leave), name: .init("com.apple.screensaver.willstop"), object: nil)
        // macOS also starts one unseen, long before it is needed, so tell that one about new picks and new versions.
        nc.addObserver(self, selector: #selector(arrive), name: .init("com.apple.screensaver.didstart"), object: nil)
        nc.addObserver(self, selector: #selector(change), name: .init("io.github.iamsuvrajeetdas.quietscape.picked"), object: nil)
        nc.addObserver(self, selector: #selector(renew), name: .init("io.github.iamsuvrajeetdas.quietscape.started"), object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(power), name: .NSProcessInfoPowerStateDidChange, object: nil)
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    override func startAnimation() {
        super.startAnimation()
        left = false
        begin()
    }

    private func begin() {
        guard scene == nil, bounds.width > 0 else { return }
        let v = SceneView(theme: Choice.theme, size: bounds.size, scale: window?.backingScaleFactor ?? 2)
        addSubview(v)
        scene = v
        power()
    }

    /// macOS may have prepared this one long ago, so look again when Low Power Mode changes and when it is shown.
    @objc private func power() {
        DispatchQueue.main.async { [weak self] in // the notification can arrive on another thread
            self?.scene?.running = !ProcessInfo.processInfo.isLowPowerModeEnabled && !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        }
    }

    override func setFrameSize(_ size: NSSize) {
        super.setFrameSize(size)
        if isAnimating, !left, scene?.frame.size != size { finish(); begin() }
    }

    override func stopAnimation() {
        finish()
        super.stopAnimation()
    }

    /// Quits the helper that macOS would otherwise keep in memory. The next start then gets a fresh one,
    /// with the newest version of Quietscape. The short wait lets the screen saver fade out first.
    @objc private func leave() {
        QuietscapeSaver.shown = false
        left = true
        finish()
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { if QuietscapeSaver.playing == 0 { exit(0) } }
    }

    @objc private func arrive() { QuietscapeSaver.shown = true; power() }

    @objc private func change() {
        guard scene != nil else { return }
        finish()
        begin()
    }

    /// The app was updated or started again. The next start gets a helper with the newest version.
    @objc private func renew() { if !QuietscapeSaver.shown { exit(0) } }

    private func finish() {
        scene?.running = false
        scene?.removeFromSuperview()
        scene = nil
    }
}
