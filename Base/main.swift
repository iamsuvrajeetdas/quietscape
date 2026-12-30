import AppKit

extension NSScreen {
    /// The free part of the menu bar just left of the notch, measured from the screen's bottom left corner.
    /// Without a notch it sits in the middle. Nil when the menu bar is hidden.
    var strip: CGRect? {
        let bar = frame.maxY - visibleFrame.maxY, height = max(safeAreaInsets.top, bar), width: CGFloat = 230
        guard bar > 10, frame.width > 3 * width else { return nil }
        let right = auxiliaryTopLeftArea.map { $0.maxX - frame.minX - 8 } ?? (frame.width + width) / 2
        return CGRect(x: (right - width).rounded(), y: frame.height - height, width: width, height: height)
    }
    static var hasNotch: Bool { screens.contains { $0.safeAreaInsets.top > 0 } }
}

final class App: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private var theme = Choice.theme
    private var windows: [(window: NSWindow, view: SceneView)] = []
    private var layout: [[CGRect]] = []
    private var status: NSStatusItem!
    private lazy var library = Library { [weak self] in self?.use($0) }
    private var notch: Notch?
    private let update = Update()
    private var userPaused = false, screenOff = false, sessionInactive = false

    func applicationDidFinishLaunching(_ n: Notification) {
        if (try? Bundle.main.bundleURL.resourceValues(forKeys: [.volumeIsReadOnlyKey]))?.volumeIsReadOnly == true {
            _ = ask("Drag Quietscape to Applications first", "Then open it from there. It cannot stay on this disk image.", ["OK"])
            exit(0)
        }
        let twins = NSRunningApplication.runningApplications(withBundleIdentifier: Bundle.main.bundleIdentifier ?? "")
        // Already running. If two copies start at the same moment, exactly one of them stays.
        if twins.contains(where: { $0.processIdentifier != getpid() && ($0.isFinishedLaunching || $0.processIdentifier < getpid()) }) { exit(0) }
        status = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        status.menu = NSMenu()
        status.menu?.delegate = self
        show(theme)
        do { try Setup.run() } catch { NSAlert(error: error).runModal() }
        if !Choice.isMade { // the very first start
            try? Choice.save(theme)
            openLibrary()
        }
        try? FileManager.default.removeItem(at: Notch.outbox) // left behind if the app was stopped the hard way
        startNotch()
        screenOff = CGDisplayIsAsleep(CGMainDisplayID()) != 0 // an update starts the app again while the display is off
        if screenOff { refresh() }
        if Choice.updates { update.start() }
        // After an update, screen saver helpers that are waiting unseen still hold the old version. This asks them to quit.
        DistributedNotificationCenter.default().postNotificationName(.init("io.github.iamsuvrajeetdas.quietscape.started"), object: nil, deliverImmediately: true)

        let nc = NotificationCenter.default, ws = NSWorkspace.shared.notificationCenter
        nc.addObserver(self, selector: #selector(displaysChanged), name: NSApplication.didChangeScreenParametersNotification, object: nil)
        nc.addObserver(self, selector: #selector(refresh), name: NSWindow.didChangeOcclusionStateNotification, object: nil)
        nc.addObserver(self, selector: #selector(refresh), name: .NSProcessInfoPowerStateDidChange, object: nil)
        ws.addObserver(self, selector: #selector(refresh), name: NSWorkspace.accessibilityDisplayOptionsDidChangeNotification, object: nil)
        ws.addObserver(self, selector: #selector(screensSlept), name: NSWorkspace.screensDidSleepNotification, object: nil)
        ws.addObserver(self, selector: #selector(screensWoke), name: NSWorkspace.screensDidWakeNotification, object: nil)
        ws.addObserver(self, selector: #selector(sessionLeft), name: NSWorkspace.sessionDidResignActiveNotification, object: nil)
        ws.addObserver(self, selector: #selector(sessionBack), name: NSWorkspace.sessionDidBecomeActiveNotification, object: nil)
    }

    private func startNotch(fresh: Bool = false) {
        guard Choice.notch else { return }
        notch = Notch()
        notch?.hide = { [weak self] in self?.toggleNotch() }
        notch?.rim.colors = theme.rim
        notch?.start(fresh: fresh)
        refresh()
    }

    @objc private func toggleNotch() {
        do { try Choice.save(notch: notch == nil) } catch { NSAlert(error: error).runModal(); return }
        if let n = notch { n.stop(); notch = nil } else { startNotch(fresh: true) }
    }

    @objc private func toggleUpdates() {
        do { try Choice.save(updates: !Choice.updates) } catch { NSAlert(error: error).runModal(); return }
        if Choice.updates { update.start() } else { update.stop() }
    }

    @objc private func openDownload() { NSWorkspace.shared.open(URL(string: Update.releases + "/latest")!) }

    func applicationWillTerminate(_ n: Notification) {
        notch?.stop()
        update.install(restart: false)
    }

    private func show(_ t: Theme, fade: Bool = false) {
        theme = t
        notch?.rim.colors = t.rim
        status.button?.image = NSImage(systemSymbolName: t.icon, accessibilityDescription: "\(t.name) wallpaper")
        layout = currentLayout
        buildWindows(fade: fade)
    }

    private var currentLayout: [[CGRect]] {
        NSScreen.screens.map { [$0.frame, $0.strip ?? .zero, CGRect(x: $0.backingScaleFactor, y: 0, width: 0, height: 0)] }
    }

    /// macOS also sends this when nothing we use has changed. Starting over then would reset the scene.
    @objc private func displaysChanged() {
        if screenOff, CGDisplayIsAsleep(CGMainDisplayID()) == 0 { screensWoke() } // in case the wake message never came
        let before = layout
        layout = currentLayout
        guard layout != before || zip(windows, NSScreen.screens).contains(where: { $0.window.frame != $1.frame }) else { return }
        buildWindows(before: before)
    }

    /// One borderless window per display, above the system wallpaper and below the desktop icons.
    /// macOS draws the menu bar over it, so the top bar scene shows through behind the menus.
    private func buildWindows(fade: Bool = false, before: [[CGRect]] = []) {
        let old = windows
        windows = zip(NSScreen.screens, layout).map { screen, place in
            if let i = before.firstIndex(of: place), i < old.count, old[i].window.frame == screen.frame { return old[i] } // nothing changed here
            let w = NSWindow(contentRect: screen.frame, styleMask: .borderless, backing: .buffered, defer: false)
            w.isReleasedWhenClosed = false
            w.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopWindow)))
            w.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
            w.ignoresMouseEvents = true
            w.hasShadow = false
            let v = SceneView(theme: theme, size: screen.frame.size, scale: screen.backingScaleFactor,
                              strip: screen.strip)
            w.contentView = v
            w.setFrame(screen.frame, display: true)
            w.alphaValue = fade ? 0 : 1
            w.orderFront(nil)
            return (w, v)
        }
        let new = windows
        NSAnimationContext.runAnimationGroup({ c in
            c.duration = fade ? 0.4 : 0
            for w in new { w.window.animator().alphaValue = 1 }
        }, completionHandler: {
            for w in old where !new.contains(where: { $0.window === w.window }) { w.view.running = false; w.window.orderOut(nil) }
        })
        refresh()
    }

    private var pauseReason: String? {
        if userPaused { return "Paused" }
        if ProcessInfo.processInfo.isLowPowerModeEnabled { return "Paused: Low Power Mode is on" }
        if NSWorkspace.shared.accessibilityDisplayShouldReduceMotion { return "Paused: Reduce Motion is on" }
        return screenOff || sessionInactive ? "Paused: display is off" : nil
    }

    @objc private func refresh() {
        DispatchQueue.main.async { [self] in // the power notification can arrive on another thread
            let ok = pauseReason == nil
            if !ok { library.rest() }
            if let r = notch?.rim { r.running = ok && r.occlusionState.contains(.visible) }
            for w in windows { w.view.running = ok && w.window.occlusionState.contains(.visible) }
        }
    }
    @objc private func screensSlept() { screenOff = true; refresh(); update.install(restart: true) }
    @objc private func screensWoke() { screenOff = false; refresh(); update.look() }
    @objc private func sessionLeft() { sessionInactive = true; refresh() }
    @objc private func sessionBack() { sessionInactive = false; refresh() }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        menu.addItem(withTitle: pauseReason ?? "Playing", action: nil, keyEquivalent: "")
        menu.addItem(.separator())
        for (i, t) in themes.enumerated() {
            let item = menu.addItem(withTitle: t.name, action: #selector(pick), keyEquivalent: "")
            item.target = self
            item.tag = i
            item.state = t.id == theme.id ? .on : .off
            item.image = NSImage(systemSymbolName: t.icon, accessibilityDescription: nil)
        }
        menu.addItem(.separator())
        menu.addItem(withTitle: "Show All Wallpapers…", action: #selector(openLibrary), keyEquivalent: "").target = self
        if !SaverSetting.isQuietscape() {
            menu.addItem(withTitle: "Choose Quietscape as Screen Saver…", action: #selector(openSaverSettings), keyEquivalent: "").target = self
        }
        if NSScreen.hasNotch {
            let item = menu.addItem(withTitle: "Notch Board", action: #selector(toggleNotch), keyEquivalent: "")
            item.target = self
            item.state = notch == nil ? .off : .on
        }
        if !Update.key.isEmpty {
            let item = menu.addItem(withTitle: "Update Automatically", action: #selector(toggleUpdates), keyEquivalent: "")
            item.target = self
            item.state = Choice.updates ? .on : .off
            if let v = update.blocked { menu.addItem(withTitle: "Download Version \(v)…", action: #selector(openDownload), keyEquivalent: "").target = self }
        }
        menu.addItem(withTitle: userPaused ? "Resume" : "Pause", action: #selector(togglePause), keyEquivalent: "").target = self
        menu.addItem(withTitle: "Remove Quietscape…", action: #selector(remove), keyEquivalent: "").target = self
        menu.addItem(withTitle: "Quit Quietscape", action: #selector(NSApplication.terminate), keyEquivalent: "q")
    }

    @objc private func openSaverSettings() {
        var pane = "ScreenSaver"
        if #available(macOS 26, *) { pane = "Wallpaper" } // screen savers moved there
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.\(pane)-Settings.extension")!)
    }

    private func ask(_ title: String, _ text: String, _ buttons: [String]) -> Bool {
        let a = NSAlert()
        a.messageText = title
        a.informativeText = text
        buttons.forEach { a.addButton(withTitle: $0) }
        NSApp.activate(ignoringOtherApps: true)
        return a.runModal() == .alertFirstButtonReturn
    }

    @objc private func remove() {
        let known = FileManager.default.fileExists(atPath: SaverSetting.before.path)
        guard ask("Remove Quietscape?", "Your own wallpaper comes back. " + (known ? "So does the screen saver you had before." : "Then choose a screen saver in System Settings.")
                  + " The app goes to the Trash.", ["Remove", "Cancel"]) else { return }
        if SaverSetting.restore() { SaverSetting.restartHelper() }
        update.stop() // or quitting would put a new version in place
        Setup.remove()
        NSWorkspace.shared.recycle([Bundle.main.bundleURL]) { _, error in
            DispatchQueue.main.async {
                if let error { NSAlert(error: error).runModal() } // for example when only an administrator may delete it
                NSApp.terminate(nil)
            }
        }
    }

    @objc private func openLibrary() { library.open(current: theme) }

    /// Opening Quietscape from Finder or Spotlight while it runs shows the window.
    func applicationShouldHandleReopen(_ app: NSApplication, hasVisibleWindows: Bool) -> Bool { openLibrary(); return false }

    @objc private func pick(_ item: NSMenuItem) { use(themes[item.tag]) }

    private func use(_ t: Theme) {
        if t.id != theme.id { // starting over would reset the scene
            show(t, fade: true)
            library.mark(t)
            do { try Choice.save(theme) } catch { NSAlert(error: error).runModal() }
            DistributedNotificationCenter.default().postNotificationName(.init("io.github.iamsuvrajeetdas.quietscape.picked"), object: nil, deliverImmediately: true)
        }
        if SaverSetting.useQuietscape() { SaverSetting.restartHelper() }
    }

    @objc private func togglePause() { userPaused.toggle(); refresh() }
}

#if CHECK // a separate test program, so the tests take no room in the app
let wanted = CommandLine.arguments.dropFirst().first
if wanted == "--live" { runLive() }
if wanted == "--cover" { runCover() }
if wanted == "--package" { // the last test before a release: would the apps out there accept this file?
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent("quietscape-package-\(getpid())")
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    let new = Update.open(try Data(contentsOf: URL(fileURLWithPath: CommandLine.arguments[2])), key: Update.key, than: "0", in: folder)
    try FileManager.default.removeItem(at: folder)
    guard let new, new.version == CommandLine.arguments[3] else { print("FAILED: the apps out there would refuse this update"); exit(1) }
    print("ok: the update is signed and complete")
    exit(0)
}
let pictures = wanted.map { URL(fileURLWithPath: $0) }
checkNotch(savingTo: pictures)
checkUpdate()
checkThemes(savingTo: pictures)
#else
switch CommandLine.arguments.dropFirst().first { // for install.sh and uninstall.sh
case "--setup":
    try Setup.run()
    exit(0)
case "--remove":
    if SaverSetting.restore() { SaverSetting.restartHelper() }
    Setup.remove()
    exit(0)
default: break
}
let app = NSApplication.shared, delegate = App()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
#endif
