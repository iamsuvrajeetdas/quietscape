#if CHECK
import AppKit

/// Tests the real windows on this Mac: ./install.sh --live. The mouse, the clipboard and the folder are test ones, the windows are real. It never changes the real clipboard.
func runLive() -> Never {
    let app = NSApplication.shared, notch = Notch(), fm = FileManager.default
    app.setActivationPolicy(.accessory)
    var failed = 0
    func expect(_ name: String, _ ok: Bool) { print(ok ? "ok      \(name)" : "FAILED  \(name)"); if !ok { failed += 1 } }
    func wait(_ s: TimeInterval) {
        let end = Date(timeIntervalSinceNow: s)
        let real: NSEvent.EventTypeMask = [.mouseMoved, .mouseEntered, .mouseExited, .scrollWheel, .leftMouseDown, .leftMouseUp, .leftMouseDragged, .rightMouseDown, .rightMouseUp]
        while end > Date() { // the real mouse must not disturb the test
            if let e = app.nextEvent(matching: .any, until: end, inMode: .default, dequeue: true), !real.contains(.init(rawValue: 1 << UInt64(e.type.rawValue))) { app.sendEvent(e) }
        }
    }
    /// Which of our windows would macOS give a click at this point to?
    func hit(_ x: CGFloat, _ y: CGFloat) -> NSWindow? {
        let n = NSWindow.windowNumber(at: NSPoint(x: x, y: y), belowWindowWithWindowNumber: 0)
        return [notch.rim, notch.sensor, notch.board].first { $0.windowNumber == n }
    }
    func send(_ type: NSEvent.EventType, to p: Panel, at s: CGPoint) {
        p.sendEvent(NSEvent.mouseEvent(with: type, location: p.convertPoint(fromScreen: s), modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                                       windowNumber: p.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1)!)
    }
    func click(_ s: Surface) {
        let c = notch.board.convertPoint(toScreen: s.convert(CGPoint(x: s.bounds.midX, y: s.bounds.midY), to: nil))
        send(.leftMouseDown, to: notch.board, at: c); send(.leftMouseUp, to: notch.board, at: c)
    }
    func scroll(_ lines: Int32, over s: Surface) {
        let e = CGEvent(scrollWheelEvent2Source: nil, units: .line, wheelCount: 1, wheel1: lines, wheel2: 0, wheel3: 0)!
        notch.board.surface.scrolled(NSEvent(cgEvent: e)!, CGPoint(x: s.frame.midX, y: s.frame.midY))
    }

    let clipboard = NSPasteboard(name: .init("\(Setup.id).check")), dir = Bundle.main.executableURL!.deletingLastPathComponent().appendingPathComponent("quietscape-live-\(getpid())")
    try! fm.createDirectory(at: dir, withIntermediateDirectories: true)
    func shoot(_ name: String, _ hue: CGFloat) { // what macOS leaves behind after a screenshot
        let f = dir.appendingPathComponent(name)
        try! sample(hue).write(to: f)
        setxattr(f.path, "com.apple.metadata:kMDItemIsScreenCapture", [1], 1, 0, 0)
    }
    func copy(_ s: String, _ extra: String? = nil) {
        clipboard.clearContents()
        clipboard.setString(s, forType: .string)
        if let extra { clipboard.setString("", forType: .init(extra)) }
    }
    clipboard.clearContents()
    shoot("First.png", 0.3)

    let far = CGPoint(x: 300, y: 300)
    (notch.mouse, notch.pasteboard, notch.folder, notch.mayWatch) = ({ far }, clipboard, { dir }, { true })
    notch.rim.colors = themes[0].rim
    app.finishLaunching()
    notch.start()
    wait(0.5)
    guard let n = notch.place?.notch else { print("No notch on this Mac."); exit(1) }
    let top = CGPoint(x: n.midX, y: n.maxY)
    let beside = [(n.minX - 2, n.midY), (n.maxX + 2, n.midY), (n.minX - 4, n.minY + 1), (n.minX - 20, n.midY), (n.maxX + 60, n.midY)]
    func free(_ when: String) { expect("clicks beside and below the notch reach the menu bar and the apps, \(when)", (beside + [(n.midX, n.minY - 4), (n.midX, n.minY - 60)]).allSatisfy { hit($0.0, $0.1) == nil }) }
    expect("closed shows only the light", !notch.board.isVisible && notch.rim.isVisible && notch.rim.size == .closed)
    expect("an old screenshot is not announced", notch.rim.size == .closed)
    expect("the light covers the notch and a little more", notch.rim.frame.contains(n) && notch.rim.frame.maxY == n.maxY)
    expect("the shape lies exactly around the real notch", notch.rim.shapeOnScreen == CGRect(x: n.minX, y: n.minY, width: n.width, height: n.height + 6)) // 6 points above the screen hide its open end
    expect("a click on the notch reaches the notch", hit(n.midX, n.midY) === notch.sensor)
    expect("the sensor lies on the notch", n.contains(notch.sensor.frame) && notch.sensor.frame.width > n.width - 2)
    free("closed")

    copy("first text"); wait(1.8)
    expect("a copied text is there, without opening the board", notch.shelf.texts.map(\.content) == [.text("first text")])
    copy("hunter2", "org.nspasteboard.ConcealedType"); wait(1.8)
    expect("a password is not", notch.shelf.texts.count == 1)

    notch.mouse = { top }; notch.sensor.surface.crossed(); wait(0.05)
    expect("nothing opens at once", !notch.board.isVisible)
    notch.mouse = { far }; notch.sensor.surface.crossed(); wait(0.3)
    expect("nothing opens when the mouse only crosses", !notch.board.isVisible)
    notch.mouse = { top }; notch.sensor.surface.crossed(); wait(0.5)
    expect("resting at the top of the screen opens the board", notch.isOpen && notch.board.isVisible)
    expect("the shape opened with it", notch.rim.size == .open && notch.rim.shapeOnScreen.contains(notch.board.frame))
    expect("clicks on the open board reach the board", hit(n.midX, n.minY - 60) === notch.board && hit(n.minX - 20, n.midY) === notch.board)
    expect("clicks beside it do not", hit(notch.board.frame.minX - 4, n.midY) == nil && hit(n.midX, notch.board.frame.minY - 4) == nil)
    expect("the screenshot is there", notch.shots.count == 1 && !notch.cards[1].isHidden && notch.cards[2].isHidden) // next to the first text

    clipboard.clearContents(); clipboard.setData(NSBitmapImageRep(data: sample(0.8))!.tiffRepresentation!, forType: .tiff); wait(1.8)
    expect("a copied picture comes in while it is open", !notch.cards[2].isHidden)
    shoot("Second.png", 0.1); wait(2)
    expect("a new screenshot too", notch.shots.count == 2 && !notch.cards[3].isHidden)
    func corner() -> NSColor? { notch.cards[0].layer.flatMap { l in Pen.picture(Board.cards[0].size, scale: 1) { l.render(in: $0.g) } }.flatMap { NSBitmapImageRep(cgImage: $0).colorAt(x: 6, y: 9) } }
    let second = dir.appendingPathComponent("Second.png"), made = try! fm.attributesOfItem(atPath: second.path)[.creationDate]!, old = corner()
    let edited = dir.appendingPathComponent("edited"); try! sample(0.6).write(to: edited) // the way Preview saves
    try! fm.setAttributes([.creationDate: made], ofItemAtPath: edited.path); setxattr(edited.path, "com.apple.metadata:kMDItemIsScreenCapture", [1], 1, 0, 0)
    rename(edited.path, second.path); wait(2)
    expect("a screenshot that someone drew on shows the drawing", old != nil && corner() != old)
    clipboard.clearContents(); clipboard.writeObjects([dir.appendingPathComponent("First.png") as NSURL]); wait(2)
    expect("a copied picture file moves to the front, not twice", notch.shelf.pictures(and: notch.shots).count == 3)
    for i in 2...8 { copy("text \(i)"); notch.poll() }
    expect("8 texts, 2 of them side by side", notch.shelf.texts.count == 8 && notch.cards.map(\.isHidden) == [false, false, true, true, true])

    click(notch.cards[1]); wait(0.2)
    expect("a click copies a text again", clipboard.string(forType: .string) == "text 7")
    expect("and nothing jumps away under the mouse", notch.shelf.texts.first?.content == .text("text 8"))
    /// Scrolls to the newest picture and gives its card.
    func pictureCard() -> Surface {
        notch.poll()
        let row = notch.shelf.row(and: notch.shots), i = row.firstIndex { !$0.isText }!, first = min(i, Board.last(texts: row.map(\.isText)))
        scroll(99, over: notch.cards[0]); scroll(-Int32(first), over: notch.cards[0])
        return notch.cards[i - first]
    }
    click(pictureCard()); wait(0.5)
    expect("a click copies a picture again", clipboard.data(forType: .png)?.prefix(4) == Data([0x89, 0x50, 0x4e, 0x47]))
    wait(1.8)
    expect("its own copies do not come back as new ones", notch.shelf.texts.count == 8 && notch.shelf.pictures(and: notch.shots).count == 3)
    scroll(99, over: notch.cards[0]); scroll(-3, over: notch.cards[0]); click(notch.cards[0]); wait(0.2)
    expect("scrolling shows older texts", clipboard.string(forType: .string) == "text 5")
    expect("a text can be dragged out", notch.cards[0].carried() as? String == "text 5")
    copy("just now"); click(notch.cards[1])
    expect("a click does not lose what was copied a moment ago", notch.shelf.texts.contains { $0.content == .text("just now") } && clipboard.string(forType: .string) == "text 4")
    click(pictureCard()); copy("newer"); wait(0.8)
    expect("a slow picture does not wipe a newer copy", clipboard.string(forType: .string) == "newer")
    let passing = fm.temporaryDirectory.appendingPathComponent("quietscape-live-\(getpid()).png")
    try! sample(0.5).write(to: passing)
    clipboard.clearContents(); clipboard.writeObjects([passing as NSURL]); wait(0.8)
    try! fm.removeItem(at: passing); wait(1.5)
    expect("a picture from a temporary file stays", notch.shelf.pictures(and: notch.shots).count == 4)
    try! fm.removeItem(at: dir.appendingPathComponent("First.png")); wait(2.5)
    expect("a deleted file leaves the board", notch.shelf.pictures(and: notch.shots).count == 3)
    try! sample(0.9).write(to: dir.appendingPathComponent("Put here.png")); wait(2)
    expect("a picture that someone puts in the folder comes first", notch.shelf.pictures(and: notch.shots).first?.content == .file(Screenshots.plain(dir.appendingPathComponent("Put here.png"))))
    try! fm.removeItem(at: dir.appendingPathComponent("Put here.png")); wait(2)
    let drag = NSPasteboard(name: .init("\(Setup.id).drag")), loose = fm.temporaryDirectory.appendingPathComponent("quietscape-drag-\(getpid()).png"), before = notch.shelf.items.count, untouched = clipboard.changeCount
    func drop(_ url: URL) -> Bool { drag.clearContents(); drag.writeObjects([url as NSURL]); return notch.sensor.surface.dropped!(drag) }
    try! sample(0.05).write(to: loose) // what the small preview of a new screenshot hands over
    expect("the notch and the board take drops", [notch.sensor, notch.board].allSatisfy { $0.surface.registeredDraggedTypes.contains(.fileURL) } && drop(loose))
    try! fm.removeItem(at: loose); wait(1.5) // gone right after the drop
    let landed = dir.appendingPathComponent(loose.lastPathComponent)
    expect("a dropped preview is saved in the folder and shown, and the clipboard is untouched", fm.fileExists(atPath: landed.path) && notch.shelf.pictures(and: notch.shots).first?.content == .file(Screenshots.plain(landed)) && clipboard.changeCount == untouched && notch.shelf.items.count == before)
    try! fm.removeItem(at: landed); wait(1)
    var slowest = 0.0
    for i in 0..<6 { // macOS moves a finished screenshot into the folder
        let new = dir.appendingPathComponent("Quick \(i).png"), out = fm.temporaryDirectory.appendingPathComponent("quietscape-quick-\(getpid()).png")
        try! sample(0.1 * CGFloat(i)).write(to: out)
        let start = Date()
        try! fm.moveItem(at: out, to: new)
        while notch.shots.first?.content != .file(Screenshots.plain(new)), Date().timeIntervalSince(start) < 3 { wait(0.01) }
        slowest = max(slowest, Date().timeIntervalSince(start))
        try! fm.removeItem(at: new); wait(0.4)
    }
    print("slowest new screenshot: \(Int(slowest * 1000)) ms")
    expect("a new screenshot is there at once", slowest < 0.25)
    expect("a file that is no picture is refused", !drop(URL(fileURLWithPath: "/etc/hosts")))
    drag.releaseGlobally()
    let files = notch.shelf.pictures(and: notch.shots).compactMap { notch.carry($0) as? URL }
    expect("pictures are dragged out as files", Set(files).count == 3 && files.allSatisfy { NSImage(contentsOf: $0) != nil })
    expect("It never takes the keyboard", !notch.board.isKeyWindow && !notch.board.canBecomeKey)
    expect("It never pushes itself to the front", NSWorkspace.shared.frontmostApplication?.processIdentifier != getpid())
    if let i = CommandLine.arguments.firstIndex(of: "--picture"), let shot = Pen.picture(Board.size, scale: 2, { notch.board.surface.layer?.render(in: $0.g) }) {
        try? NSBitmapImageRep(cgImage: shot).representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[i + 1])) // what the windows really hold
    }

    clipboard.clearContents(); clipboard.setString("https://example.com/link", forType: .URL); notch.poll()
    expect("a link without plain text is there", notch.shelf.texts.first?.content == .text("https://example.com/link"))
    clipboard.clearContents(); clipboard.setData(Data("<p>only a <b>web page</b></p>".utf8), forType: .html); notch.poll()
    expect("a text that comes only as a web page is there", notch.shelf.texts.first?.content == .text("only a web page"))

    var wrong = 0
    let end = Date() + 8
    while Date() < end { // everything at once, in any order
        let name = "R\(Int.random(in: 0..<12)).png"
        switch Int.random(in: 0..<11) {
        case 0: notch.mouse = { top }; notch.sensor.surface.crossed()
        case 1: notch.mouse = { far }; notch.board.surface.crossed()
        case 2: copy("random \(Int.random(in: 0..<99))")
        case 3: clipboard.clearContents(); clipboard.setData(sample(CGFloat.random(in: 0...1), 60, 40), forType: .png)
        case 4: notch.cards.randomElement()!.clicked(.zero)
        case 5: if !notch.isOpen { notch.rim.crossed() }
        case 6: scroll(Int32.random(in: -9...9), over: notch.cards[0])
        case 7: shoot(name, CGFloat.random(in: 0...1))
        case 8: try? fm.removeItem(at: dir.appendingPathComponent(name))
        case 9: NotificationCenter.default.post(name: NSApplication.didChangeScreenParametersNotification, object: nil)
        default: wait(Double.random(in: 0...0.2))
        }
        wait(0.002)
        let sane = notch.isOpen == notch.board.isVisible && notch.isOpen == (notch.rim.size == .open) && !notch.board.isKeyWindow && notch.shelf.texts.count <= Shelf.texts && notch.shelf.pictures(and: notch.shots).count <= Shelf.pictures
        let shown = !notch.isOpen || notch.cards.filter { !$0.isHidden }.map(\.frame) == Board.layout(texts: notch.shelf.row(and: notch.shots).dropFirst(notch.first).map(\.isText))
        if !sane || !shown { wrong += 1 }
    }
    expect("8 seconds of random actions", wrong == 0)
    notch.mouse = { top }; notch.sensor.surface.crossed(); wait(1.5)
    notch.cards[0].dragging(true); notch.mouse = { far }; notch.board.surface.crossed(); wait(1.8)
    expect("it stays open during a drag", notch.isOpen)
    NotificationCenter.default.post(name: NSApplication.didChangeScreenParametersNotification, object: nil); wait(0.2)
    expect("with its black shape, even if the display changes", notch.isOpen && notch.rim.size == .open)
    notch.cards[0].dragging(false); wait(0.3)
    expect("and closes after it", !notch.isOpen && !notch.board.isVisible && notch.rim.size == .closed)
    free("closed again")
    notch.mouse = { CGPoint(x: n.midX, y: n.minY - 6) }; notch.rim.crossed(); wait(0.4)
    expect("it opens when the mouse comes near from below", notch.isOpen)
    notch.mouse = { far }; notch.board.surface.crossed(); wait(0.4)
    notch.mouse = { CGPoint(x: n.maxX + 6, y: n.midY) }; notch.rim.crossed(); wait(0.4)
    expect("but not for the menu bar beside it", !notch.isOpen)
    notch.mouse = { far }; wait(6)
    shoot("Third.png", 0.7); wait(1.6)
    expect("a new screenshot is announced while it is closed", notch.rim.size == .saved && !notch.isOpen)
    free("while it says so")
    wait(3)
    expect("for a moment, and only once", notch.rim.size == .closed)
    notch.rim.running = true; wait(0.5); notch.rim.running = false
    notch.mouse = { top }; notch.sensor.surface.crossed(); wait(1.8)
    notch.mouse = { far }; wait(1.8)
    expect("it closes even if macOS never says that the mouse left", !notch.isOpen)
    notch.mouse = { top }; notch.sensor.surface.crossed(); notch.sensor.surface.clicked(.zero); wait(0.05)
    notch.mouse = { far }; notch.sensor.surface.crossed(); wait(0.4)
    expect("a quick click in passing does not leave it open", !notch.isOpen)
    notch.sensor.surface.clicked(.zero); wait(2.5)
    expect("opened by VoiceOver, it stays open without the mouse", notch.isOpen)
    notch.sensor.surface.clicked(.zero); wait(0.1)
    expect("VoiceOver can close it too", !notch.isOpen)
    notch.sensor.surface.clicked(.zero)
    try? fm.removeItem(at: dir); wait(1.8)
    expect("a folder it may not read is said, not hidden", notch.blocked)
    notch.mouse = { top }; wait(1.8); notch.mouse = { far }; wait(1.8)

    if CommandLine.arguments.contains("--fullscreen") {
        func onScreen(_ w: NSWindow) -> Bool {
            let all = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] ?? []
            return all.contains { $0[kCGWindowNumber as String] as? Int == w.windowNumber }
        }
        expect("on the screen before", onScreen(notch.sensor))
        let cover = Process()
        cover.executableURL = Bundle.main.executableURL
        cover.arguments = ["--cover"]
        try? cover.run()
        // macOS takes its time when another app is in front, so wait for the window itself.
        func covered() -> Bool {
            let all = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] ?? []
            return all.contains { $0[kCGWindowOwnerPID as String] as? Int32 == cover.processIdentifier && ($0[kCGWindowBounds as String] as? [String: CGFloat])?["Width"] == NSScreen.main?.frame.width }
        }
        for _ in 0..<40 where cover.isRunning && !covered() { wait(0.2) }
        expect("the full screen window came up", covered()); wait(1.2)
        expect("hidden in a full screen app", !onScreen(notch.sensor) && !onScreen(notch.rim) && !notch.rim.occlusionState.contains(.visible))
        cover.waitUntilExit()
        wait(2)
        expect("back afterwards", onScreen(notch.sensor) && onScreen(notch.rim) && notch.rim.shapeOnScreen.contains(n))
    }
    notch.mouse = { top }; notch.sensor.surface.crossed(); wait(0.5)
    notch.stop(); copy("after the end"); wait(1.2)
    expect("switched off, it is gone and collects nothing", !notch.rim.isVisible && !notch.sensor.isVisible && !notch.board.isVisible && !notch.shelf.texts.contains { $0.content == .text("after the end") })
    weak var gone: Notch?
    var fresh = false
    autoreleasepool { let n = Notch(); n.pasteboard = clipboard; n.folder = { dir }; n.start(fresh: true); fresh = n.shelf.items.isEmpty; gone = n; n.stop() }
    wait(0.5)
    expect("switched on again, it leaves out what was copied in between", fresh)
    expect("and its memory is free again", gone == nil)
    clipboard.releaseGlobally()

    // The window with all wallpapers. Its choice goes nowhere, so the saved one stays.
    var picked: [String] = []
    weak var closed: Library?
    autoreleasepool {
        let library = Library { picked.append($0.id) }
        closed = library
        library.open(current: themes[1]); wait(0.5)
        let page = (library.window!.contentView as! NSScrollView).documentView!
        expect("the window shows every wallpaper", library.cards.count == themes.count && library.cards.allSatisfy { page.bounds.contains($0.frame) })
        expect("without scrolling, up to 8 of them", themes.count > 8 || page.frame.height <= library.window!.contentView!.frame.height)
        expect("the one in use is marked", library.cards.map(\.chosen) == themes.map { $0.id == themes[1].id })
        _ = library.cards[2].accessibilityPerformPress(); library.mark(themes[2]); wait(0.6)
        library.allowed = false; library.windowDidBecomeKey(Notification(name: NSWindow.didBecomeKeyNotification))
        expect("paused, the large picture stays still", !library.playing)
        library.allowed = true
        expect("and it goes on afterwards", library.playing == library.window!.isKeyWindow)
        expect("a press picks another one", picked == [themes[2].id] && library.cards.filter(\.chosen).map(\.theme.id) == picked)
        library.window!.close(); wait(0.3)
        expect("closed, it keeps nothing", library.window == nil && library.cards.isEmpty)
    }
    wait(0.5)
    expect("and its memory is free too", closed == nil)

    // The real clipboard and screenshots, only read and only counted.
    let types = (NSPasteboard.general.types ?? []).map(\.rawValue)
    print("the real clipboard right now: \(Shelf.kind(of: types, text: NSPasteboard.general.string(forType: .string)).map { "\($0)" } ?? "nothing it keeps"), real screenshots: \((try? Screenshots.newest(Shelf.pictures, in: Screenshots.folder).count).map(String.init) ?? "no access")")
    print(failed == 0 ? "The live test passed." : "\(failed) failed.")
    exit(failed == 0 ? 0 : 1)
}
/// A full screen app for the test above. It leaves after 4 seconds.
func runCover() -> Never {
    let app = NSApplication.shared
    app.setActivationPolicy(.regular)
    let w = NSWindow(contentRect: CGRect(x: 400, y: 300, width: 500, height: 300), styleMask: [.titled, .resizable], backing: .buffered, defer: false)
    w.title = "Full screen test"
    w.collectionBehavior = .fullScreenPrimary
    w.makeKeyAndOrderFront(nil)
    app.activate(ignoringOtherApps: true)
    DispatchQueue.main.async { w.toggleFullScreen(nil) }
    DispatchQueue.main.asyncAfter(deadline: .now() + 11) { w.toggleFullScreen(nil) }
    DispatchQueue.main.asyncAfter(deadline: .now() + 12.5) { exit(0) }
    app.run()
    exit(0)
}
#endif
