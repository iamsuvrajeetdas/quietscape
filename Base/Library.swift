import AppKit

/// The window that holds every wallpaper. Each card is the real scene, small. It moves while the pointer is on it.
/// Closing the window throws the scenes away, so it costs nothing while closed.
final class Library: NSObject, NSWindowDelegate {
    private let choose: (Theme) -> Void
    private var window: NSWindow?
    private var cards: [Card] = []

    init(choose: @escaping (Theme) -> Void) { self.choose = choose }

    func open(current: Theme) {
        if window == nil { build() }
        mark(current)
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
        window?.makeFirstResponder(nil) // no focus ring until the Tab key is used
    }

    func mark(_ theme: Theme) { for c in cards { c.chosen = c.theme.id == theme.id } }

    /// Stops the previews. The pointer may still rest on a card while nobody can see it.
    func rest() { cards.forEach { $0.scene.running = false } }
    func windowDidResignKey(_ n: Notification) { rest() }
    func windowDidChangeOcclusionState(_ n: Notification) { if window?.occlusionState.contains(.visible) != true { rest() } }

    func windowWillClose(_ n: Notification) {
        rest()
        cards = []
        window = nil
    }

    private func build() {
        let gap: CGFloat = 24, columns = 2, rows = CGFloat((themes.count + columns - 1) / columns)
        let width = gap + CGFloat(columns) * (Card.size.width + gap), height = gap + rows * (Card.size.height + gap)
        let page = Page(frame: CGRect(x: 0, y: 0, width: width, height: height + 32))
        cards = themes.enumerated().map { i, t in
            let c = Card(t) { [weak self] in self?.choose(t) }
            c.setFrameOrigin(CGPoint(x: gap + CGFloat(i % columns) * (Card.size.width + gap),
                                     y: gap + CGFloat(i / columns) * (Card.size.height + gap)))
            page.addSubview(c)
            return c
        }
        let hint = NSTextField(labelWithString: NSScreen.hasNotch ? "Rest the mouse on the notch to see what you copied and captured last. The menu can switch this off."
            : "To add your own, see github.com/iamsuvrajeetdas/quietscape")
        hint.font = .systemFont(ofSize: 13)
        hint.textColor = .secondaryLabelColor
        hint.sizeToFit()
        hint.setFrameOrigin(CGPoint(x: gap + 4, y: height))
        page.addSubview(hint)

        let scroll = NSScrollView(frame: CGRect(x: 0, y: 0, width: width, height: min(page.frame.height, 720)))
        scroll.documentView = page
        scroll.hasVerticalScroller = page.frame.height > 720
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

/// One wallpaper: its scene, name and mood. Works with the mouse, the keyboard and VoiceOver.
private final class Card: NSView {
    static let size = CGSize(width: 440, height: 340)

    let theme: Theme, scene: SceneView
    private let choose: () -> Void
    var chosen = false {
        didSet {
            scene.layer?.borderWidth = chosen ? 3 : 0
            name.stringValue = chosen ? "\(theme.name), in use" : theme.name
            setAccessibilityValue(chosen ? "In use" : nil)
        }
    }
    private let name = NSTextField(labelWithString: "")

    init(_ theme: Theme, choose: @escaping () -> Void) {
        self.theme = theme
        self.choose = choose
        let picture = CGSize(width: Card.size.width, height: 284)
        scene = SceneView(theme: theme, size: picture, scale: NSScreen.main?.backingScaleFactor ?? 2,
                          strip: CGRect(x: 105, y: picture.height - 38, width: 230, height: 33))
        super.init(frame: CGRect(origin: .zero, size: Card.size))
        scene.setFrameOrigin(CGPoint(x: 0, y: Card.size.height - picture.height))
        scene.layer?.cornerRadius = 12
        scene.layer?.masksToBounds = true
        scene.layer?.borderColor = accent
        addSubview(scene)
        let mood = NSTextField(labelWithString: theme.mood)
        name.font = .systemFont(ofSize: 15, weight: .medium)
        mood.font = .systemFont(ofSize: 13)
        mood.textColor = .secondaryLabelColor
        name.frame = CGRect(x: 2, y: 26, width: Card.size.width - 4, height: 20)
        mood.frame = CGRect(x: 2, y: 6, width: Card.size.width - 4, height: 18)
        addSubview(name)
        addSubview(mood)
        addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseEnteredAndExited, .activeInKeyWindow, .inVisibleRect], owner: self))
        setAccessibilityElement(true)
        setAccessibilityRole(.button)
        setAccessibilityLabel("\(theme.name). \(theme.mood)")
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    private var mayMove: Bool { !ProcessInfo.processInfo.isLowPowerModeEnabled && !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion }
    override func mouseEntered(with e: NSEvent) { scene.running = mayMove }
    override func mouseExited(with e: NSEvent) { scene.running = false }
    override func hitTest(_ p: NSPoint) -> NSView? { super.hitTest(p) == nil ? nil : self }
    override func mouseUp(with e: NSEvent) { if bounds.contains(convert(e.locationInWindow, from: nil)) { choose() } }
    override func accessibilityPerformPress() -> Bool { choose(); return true }

    override var acceptsFirstResponder: Bool { true }
    override var canBecomeKeyView: Bool { true }
    override func keyDown(with e: NSEvent) { [" ", "\r"].contains(e.charactersIgnoringModifiers) ? choose() : super.keyDown(with: e) }
    override var focusRingMaskBounds: NSRect { scene.frame }
    override func drawFocusRingMask() { NSBezierPath(roundedRect: scene.frame, xRadius: 12, yRadius: 12).fill() }
}
