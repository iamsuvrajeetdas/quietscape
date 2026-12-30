import AppKit

/// The window that holds every wallpaper: the one in use is large, and beside it is a card for each. A card moves while the pointer is on it.
/// Closing the window throws the scenes away, so it costs nothing while closed.
final class Library: NSObject, NSWindowDelegate {
    private let choose: (Theme) -> Void
    private(set) var window: NSWindow?, cards: [Card] = []
    private var stage = Stage()

    init(choose: @escaping (Theme) -> Void) { self.choose = choose }

    func open(current: Theme) {
        if window == nil { stage = Stage(); build() }
        mark(current)
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
        window?.makeFirstResponder(nil) // no focus ring until the Tab key is used
    }

    func mark(_ theme: Theme) {
        if window == nil { return }
        for c in cards { c.chosen = c.theme.id == theme.id }
        stage.show(theme)
    }

    /// False while the app is paused.
    var allowed = true { didSet { if allowed { play() } else { rest() } } }
    var playing: Bool { stage.running }
    private func play() { stage.running = allowed && window?.isKeyWindow == true }

    /// Stops the previews. The pointer may still rest on a card while nobody can see it.
    func rest() { cards.forEach { $0.scene.running = false }; stage.running = false }
    func windowDidBecomeKey(_ n: Notification) { play() }
    func windowDidResignKey(_ n: Notification) { rest() }
    func windowDidChangeOcclusionState(_ n: Notification) { if window?.occlusionState.contains(.visible) != true { rest() } else { play() } }

    func windowWillClose(_ n: Notification) {
        rest()
        (cards, window, stage) = ([], nil, Stage())
    }

    private func build() {
        let edge: CGFloat = 28, columns = 2, rows = (themes.count + columns - 1) / columns, gap: CGFloat = 16
        let left = edge + Stage.size.width + edge
        let width = left + CGFloat(columns) * (Card.size.width + gap) - gap + edge
        let height = max(CGFloat(rows) * (Card.size.height + gap) - gap, Stage.size.height + 116) + edge + 12
        let page = Page(frame: CGRect(x: 0, y: 0, width: width, height: height))
        cards = themes.enumerated().map { i, t in
            let c = Card(t) { [weak self] in self?.choose(t) }
            c.setFrameOrigin(CGPoint(x: left + CGFloat(i % columns) * (Card.size.width + gap), y: 12 + CGFloat(i / columns) * (Card.size.height + gap)))
            page.addSubview(c)
            return c
        }
        stage.setFrameOrigin(CGPoint(x: edge, y: 12))
        page.addSubview(stage)
        let hint = NSTextField(wrappingLabelWithString: NSScreen.hasNotch ? "Move the mouse to the notch to see what you copied and captured last."
            : "To add your own, see github.com/iamsuvrajeetdas/quietscape")
        hint.isSelectable = false
        hint.font = .systemFont(ofSize: 12)
        hint.textColor = .secondaryLabelColor
        hint.frame = CGRect(x: edge, y: height - edge - 16, width: Stage.size.width, height: 16)
        page.addSubview(hint)

        let scroll = NSScrollView(frame: CGRect(x: 0, y: 0, width: width, height: min(height, 720)))
        scroll.documentView = page
        scroll.hasVerticalScroller = height > 720
        scroll.backgroundColor = NSColor(cgColor: themes[0].ground)!
        let w = Window(contentRect: scroll.frame, styleMask: [.titled, .closable], backing: .buffered, defer: false)
        w.title = "Wallpapers"
        w.appearance = NSAppearance(named: .darkAqua)
        w.titlebarAppearsTransparent = true
        w.backgroundColor = scroll.backgroundColor
        w.isReleasedWhenClosed = false
        w.contentView = scroll
        w.delegate = self
        w.center()
        window = w
    }

    /// Closes with Cmd+W or Esc. The app has no menu of its own that would do this.
    private final class Window: NSWindow {
        override func performKeyEquivalent(with e: NSEvent) -> Bool {
            guard e.modifierFlags.contains(.command), e.charactersIgnoringModifiers == "w" else { return super.performKeyEquivalent(with: e) }
            performClose(nil)
            return true
        }
        override func cancelOperation(_ sender: Any?) { performClose(nil) }
    }

    private final class Page: NSView { override var isFlipped: Bool { true } }
}

/// May a preview move?
private var mayMove: Bool { !ProcessInfo.processInfo.isLowPowerModeEnabled && !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion }

/// The wallpaper that is in use, large and alive, with its name and mood.
private final class Stage: NSView {
    static let size = CGSize(width: 680, height: 440)
    private let name = NSTextField(labelWithString: ""), mood = NSTextField(labelWithString: ""), state = NSTextField(labelWithString: "On your desktop now")
    private var scene: SceneView?, id: String?
    var running = false { didSet { scene?.running = running && mayMove } }

    init() {
        super.init(frame: CGRect(x: 0, y: 0, width: Stage.size.width, height: Stage.size.height + 90))
        name.font = .systemFont(ofSize: 24, weight: .semibold)
        for l in [mood, state] { l.font = .systemFont(ofSize: 14); l.textColor = .secondaryLabelColor }
        state.alignment = .right
        name.frame = CGRect(x: 0, y: Stage.size.height + 16, width: Stage.size.width - 160, height: 30)
        state.frame = CGRect(x: Stage.size.width - 160, y: Stage.size.height + 24, width: 160, height: 18)
        mood.frame = CGRect(x: 0, y: Stage.size.height + 50, width: Stage.size.width, height: 18)
        for l in [name, mood, state] { addSubview(l) }
    }

    required init?(coder: NSCoder) { fatalError("not used") }
    override var isFlipped: Bool { true }

    func show(_ t: Theme) {
        guard t.id != id else { return }
        let old = scene, new = SceneView(theme: t, size: Stage.size, scale: NSScreen.main?.backingScaleFactor ?? 2,
                                         strip: CGRect(x: (Stage.size.width - 230) / 2, y: Stage.size.height - 38, width: 230, height: 33))
        new.layer?.cornerRadius = 14
        new.layer?.masksToBounds = true
        (id, scene, name.stringValue, mood.stringValue) = (t.id, new, t.name, t.mood)
        addSubview(new)
        new.alphaValue = old == nil ? 1 : 0
        NSAnimationContext.runAnimationGroup({ c in c.duration = 0.4; new.animator().alphaValue = 1 }, completionHandler: { old?.removeFromSuperview() })
        old?.running = false
        new.running = running && mayMove
    }
}

/// One wallpaper: its scene and name. The one in use has a line of its own colors around it, like the notch. Works with the mouse, the keyboard and VoiceOver.
final class Card: NSView {
    static let size = CGSize(width: 176, height: 136), picture = CGSize(width: 176, height: 112)

    let theme: Theme, scene: SceneView
    private let choose: () -> Void, ring = CALayer(), name = NSTextField(labelWithString: "")
    var chosen = false { didSet { setAccessibilityValue(chosen ? "In use" : nil); light() } }
    private var aimed = false { didSet { light() } }

    init(_ theme: Theme, choose: @escaping () -> Void) {
        self.theme = theme
        self.choose = choose
        // Painted at twice the size and shown at half, so the whole scene fits.
        scene = SceneView(theme: theme, size: CGSize(width: Card.picture.width * 2, height: Card.picture.height * 2), scale: NSScreen.main?.backingScaleFactor ?? 2)
        super.init(frame: CGRect(origin: .zero, size: Card.size))
        let photo = NSView(frame: CGRect(x: 0, y: Card.size.height - Card.picture.height, width: Card.picture.width, height: Card.picture.height)), root = CALayer(), frame = CALayer()
        photo.layer = root
        photo.wantsLayer = true
        ring.frame = CGRect(origin: .zero, size: Card.picture).insetBy(dx: -3, dy: -3)
        ring.cornerRadius = 12
        ring.masksToBounds = true
        frame.frame = CGRect(origin: .zero, size: Card.picture)
        frame.cornerRadius = 9
        frame.masksToBounds = true
        scene.layer!.anchorPoint = .zero
        scene.layer!.bounds.size = scene.frame.size
        scene.layer!.position = .zero
        scene.layer!.setAffineTransform(CGAffineTransform(scaleX: 0.5, y: 0.5))
        frame.addSublayer(scene.layer!)
        root.addSublayer(ring)
        root.addSublayer(frame)
        addSubview(photo)
        name.font = .systemFont(ofSize: 13, weight: .medium)
        name.frame = CGRect(x: 0, y: 0, width: Card.size.width, height: 18)
        addSubview(name)
        name.stringValue = theme.name
        toolTip = theme.mood
        light()
        addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseEnteredAndExited, .activeInKeyWindow, .inVisibleRect], owner: self))
        setAccessibilityElement(true)
        setAccessibilityRole(.button)
        setAccessibilityLabel("\(theme.name). \(theme.mood)")
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    private func light() {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        ring.contents = chosen ? Rim.blend(theme.rim) : nil
        ring.backgroundColor = aimed ? CGColor(gray: 1, alpha: 0.35) : nil
        CATransaction.commit()
        name.textColor = chosen || aimed ? .labelColor : .secondaryLabelColor
    }

    override func mouseEntered(with e: NSEvent) { aimed = true; scene.running = mayMove }
    override func mouseExited(with e: NSEvent) { aimed = false; scene.running = false }
    override func hitTest(_ p: NSPoint) -> NSView? { super.hitTest(p) == nil ? nil : self }
    override func mouseUp(with e: NSEvent) { if bounds.contains(convert(e.locationInWindow, from: nil)) { choose() } }
    override func accessibilityPerformPress() -> Bool { choose(); return true }

    override var acceptsFirstResponder: Bool { true }
    override var canBecomeKeyView: Bool { true }
    override func keyDown(with e: NSEvent) { [" ", "\r"].contains(e.charactersIgnoringModifiers) ? choose() : super.keyDown(with: e) }
    override var focusRingMaskBounds: NSRect { CGRect(x: 0, y: Card.size.height - Card.picture.height, width: Card.picture.width, height: Card.picture.height) }
    override func drawFocusRingMask() { NSBezierPath(roundedRect: focusRingMaskBounds, xRadius: 9, yRadius: 9).fill() }
}
