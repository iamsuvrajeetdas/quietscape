import AppKit

/// A piece of a window: it paints, and it reports the mouse.
final class Surface: NSView, NSDraggingSource {
    var paint: (Pen) -> Void = { _ in }
    var crossed: () -> Void = {}
    var clicked: (CGPoint) -> Void = { _ in }
    var scrolled: (NSEvent, CGPoint) -> Void = { _, _ in }
    /// Takes what is dropped here. Says no to what it cannot keep.
    var dropped: ((NSPasteboard) -> Bool)? { didSet { registerForDraggedTypes([.fileURL, .png, .tiff, .string, .URL]) } }
    /// What a drag out of here takes along.
    var carried: () -> NSPasteboardWriting? = { nil }
    var dragging: (Bool) -> Void = { _ in }
    /// What VoiceOver says. Empty for a piece without a job of its own.
    var spoken: () -> String = { "" }
    var aimed = false
    private var down: NSEvent?

    override var isFlipped: Bool { true }
    // macOS would draw this with the graphics chip, and that costs 48 MB. A small picture made here costs almost nothing.
    override var wantsUpdateLayer: Bool { true }
    override func updateLayer() { layer?.contents = Pen.picture(bounds.size, scale: window?.backingScaleFactor ?? 2, paint) }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        trackingAreas.forEach(removeTrackingArea)
        addTrackingArea(NSTrackingArea(rect: bounds, options: [.mouseEnteredAndExited, .activeAlways], owner: self))
    }
    override func mouseEntered(with e: NSEvent) { aimed = true; crossed() }
    override func mouseExited(with e: NSEvent) { aimed = false; crossed() }
    override func acceptsFirstMouse(for e: NSEvent?) -> Bool { true }
    override func scrollWheel(with e: NSEvent) { superview is Surface ? super.scrollWheel(with: e) : scrolled(e, convert(e.locationInWindow, from: nil)) }

    override func mouseDown(with e: NSEvent) { down = e }
    override func mouseUp(with e: NSEvent) {
        let p = convert(e.locationInWindow, from: nil)
        if down != nil, bounds.contains(p) { clicked(p) }
        down = nil
    }
    override func mouseDragged(with e: NSEvent) {
        guard let d = down, hypot(e.locationInWindow.x - d.locationInWindow.x, e.locationInWindow.y - d.locationInWindow.y) > 4, let thing = carried() else { return }
        down = nil
        let item = NSDraggingItem(pasteboardWriter: thing)
        if let i = Pen.picture(bounds.size, scale: 2, paint) { item.setDraggingFrame(bounds, contents: NSImage(cgImage: i, size: bounds.size)) }
        dragging(true)
        beginDraggingSession(with: [item], event: d, source: self)
    }
    override func draggingEntered(_ i: NSDraggingInfo) -> NSDragOperation {
        if i.draggingSource is Surface { return [] } // it lies here already
        crossed()
        return .copy
    }
    override func draggingExited(_ i: NSDraggingInfo?) { crossed() }
    override func performDragOperation(_ i: NSDraggingInfo) -> Bool { dropped?(i.draggingPasteboard) ?? false }
    override func draggingEnded(_ i: NSDraggingInfo) { crossed() }

    /// Only a copy, so nobody can move the screenshot itself away.
    func draggingSession(_ s: NSDraggingSession, sourceOperationMaskFor c: NSDraggingContext) -> NSDragOperation { .copy }
    func draggingSession(_ s: NSDraggingSession, endedAt p: NSPoint, operation: NSDragOperation) { dragging(false) }

    override func isAccessibilityElement() -> Bool { !spoken().isEmpty }
    override func accessibilityRole() -> NSAccessibility.Role? { .button }
    override func accessibilityLabel() -> String? { spoken() }
    override func accessibilityPerformPress() -> Bool { clicked(.zero); return true }
}

/// A window that never takes the keyboard. A click on a copy and then Command V must reach the app in front.
final class Panel: NSPanel {
    let surface = Surface()

    init() {
        super.init(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        level = .init(NSWindow.Level.statusBar.rawValue + 1) // over the shape of the notch
        collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenNone] // the last one keeps it out of full screen apps
        backgroundColor = .clear
        isOpaque = false
        hasShadow = false
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        animationBehavior = .none
        ignoresMouseEvents = false // said out loud, or macOS lets clicks through where a window is clear
        contentView = surface
    }
    override var canBecomeKey: Bool { false }
}

/// The board behind the notch: what was copied or captured last. `hide` is what its right click menu does.
final class Notch: NSObject {
    var hide: () -> Void = {}
    /// `rim` draws the shape and its light, and never takes a click. `sensor` lies exactly on the notch and feels the mouse. `board` holds the cards and is only there while it is open.
    /// So a closed board can never catch a click that is meant for the menu bar.
    let rim = Rim(), sensor = Panel(), board = Panel()
    let cards = Board.cards.map { Surface(frame: $0) }
    // The live test uses its own mouse, clipboard and folder.
    var mouse = { NSEvent.mouseLocation }, pasteboard = NSPasteboard.general, folder = { Screenshots.folder }

    private(set) var place: Place?, isOpen = false, shelf = Shelf(), shots: [Shelf.Item] = [], blocked = false
    private var small: [String: (image: CGImage, changed: Date?)] = [:], watch: Timer?, settle: Timer?, clock: Timer?, quiet: Timer?
    private(set) var first = 0
    private var rolled: CGFloat = 0
    private var copied: (key: String, until: Date)?
    /// The last change of the clipboard that it has seen, and the last change of the folder.
    private var seen = -1, read: Date?
    /// The mouse has been on the open board. VoiceOver can open it while the mouse is somewhere else.
    private var held = false
    private var isDragging = false, isSearching = false
    /// Screenshots up to this moment were already announced.
    private var announced = Date()
    /// Is it a folder of its own? Then it may look there while the board is closed, and shows every picture in it.
    var mayWatch = { Screenshots.chosen.map(Screenshots.isOpenToAll) ?? false }
    /// The folder, if every picture in it belongs on the board.
    private var ownFolder: URL? { let f = folder(); return mayWatch() && !Screenshots.isMixed(f) ? f : nil }
    /// macOS calls the moment something in the folder changes. The clock only helps out when that fails.
    private var ear: DispatchSourceFileSystemObject?, heard: String?
    /// The folder has a queue of its own, because reading it waits as long as macOS asks for permission.
    private let folderWork = DispatchQueue(label: "\(Setup.id).folder", qos: .userInitiated, autoreleaseFrequency: .workItem),
                work = DispatchQueue(label: "\(Setup.id).pictures", qos: .userInitiated, autoreleaseFrequency: .workItem)
    /// Only for a copied picture that is dragged out, because most apps want a file.
    static let outbox = FileManager.default.temporaryDirectory.appendingPathComponent(Setup.id)

    /// `fresh` leaves out what was copied before, while the board was switched off.
    func start(fresh: Bool = false) {
        announced = Date()
        if fresh { seen = pasteboard.changeCount }
        let menu = NSMenu()
        menu.addItem(withTitle: "Hide Notch Board", action: #selector(hideBoard), keyEquivalent: "").target = self
        for p in [sensor, board] {
            p.surface.menu = menu // right click
            p.surface.crossed = { [weak self] in self?.mouseCrossed() }
            p.surface.dropped = { [weak self] in self?.collect($0, dropped: true) ?? false }
        }
        rim.crossed = { [weak self] in self?.mouseCrossed() }
        sensor.surface.clicked = { [weak self] _ in
            guard let self else { return }
            if self.isOpen, !self.held { self.close() } else { self.open() } // VoiceOver opened it, so VoiceOver can close it
        }
        sensor.surface.spoken = { "Your copies and screenshots" }
        board.surface.paint = { [weak self] pen in self?.paintBoard(pen) }
        board.surface.scrolled = { [weak self] e, _ in self?.scroll(e) }
        board.surface.clicked = { [weak self] _ in
            if self?.blocked == true { NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_FilesAndFolders")!) }
        }
        for (i, s) in cards.enumerated() {
            prepare(s) { [weak self] in self.flatMap { $0.row.dropFirst($0.first + i).first } }
        }

        NotificationCenter.default.addObserver(self, selector: #selector(findNotch), name: NSApplication.didChangeScreenParametersNotification, object: nil)
        findNotch()
        poll()
        watch = .scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in self?.poll() }
        watch?.tolerance = 0.1 // lets macOS do it together with other work
    }

    /// Forgets everything it collected.
    func stop() {
        NotificationCenter.default.removeObserver(self)
        for t in [watch, settle, clock, quiet] { t?.invalidate() }
        ear?.cancel()
        rim.running = false
        for p in [rim, sensor, board] { p.close() }
        try? FileManager.default.removeItem(at: Self.outbox)
    }

    @objc private func hideBoard() { hide() }

    /// Everything one picture or one text on the board does.
    private func prepare(_ s: Surface, _ item: @escaping () -> Shelf.Item?) {
        board.surface.addSubview(s)
        s.crossed = { [weak s] in s?.needsDisplay = true }
        s.paint = { [weak self, weak s] pen in
            guard let self, let s, let i = item() else { return }
            let done = self.copied?.key == i.key
            if case .text(let t) = i.content { pen.text(Shelf.line(t), size: s.bounds.size, aimed: s.aimed, copied: done) } else { pen.picture(self.small[i.key]?.image, aimed: s.aimed, copied: done) }
        }
        s.clicked = { [weak self] _ in if let i = item() { self?.copy(i) } }
        s.carried = { [weak self] in item().flatMap { self?.carry($0) } }
        s.dragging = { [weak self] on in
            self?.isDragging = on
            if !on { self?.mouseCrossed() }
        }
        s.spoken = {
            guard let i = item() else { return "" }
            switch i.content {
            case .text(let t): return "Copy text: " + Shelf.line(t)
            case .image: return "Copy picture from " + DateFormatter.localizedString(from: i.date, dateStyle: .short, timeStyle: .short)
            case .file(let f): return "Copy " + f.lastPathComponent
            }
        }
    }

    // MARK: Collecting

    private var row: [Shelf.Item] { shelf.row(and: shots) }

    /// Listens to the folder. Starts over when another folder is chosen or this one was deleted.
    private func listen() {
        let path = place != nil && mayWatch() ? folder().path : nil
        if path == heard { return }
        ear?.cancel()
        (ear, heard) = (nil, nil)
        guard let path, case let f = Darwin.open(path, O_EVTONLY), f >= 0 else { return }
        let e = DispatchSource.makeFileSystemObjectSource(fileDescriptor: f, eventMask: [.write, .delete, .rename], queue: .main)
        e.setEventHandler { [weak self, unowned e] in
            if !e.data.isDisjoint(with: [.delete, .rename]) { self?.heard = nil; e.cancel() }
            self?.findPictures()
        }
        e.setCancelHandler { Darwin.close(f) }
        e.resume()
        (ear, heard) = (e, path)
    }

    /// Looks for a new copy. macOS has no message for that, only a number that goes up.
    func poll() {
        listen()
        if place != nil, !isOpen, mayWatch(), folderMoved { findPictures() } // a new screenshot is announced, even while it is closed
        guard place != nil, pasteboard.changeCount != seen else { return } // without a notch it collects nothing
        seen = pasteboard.changeCount
        collect(pasteboard)
    }

    /// Puts a copy or a drop on the board. False when it holds nothing to keep.
    @discardableResult func collect(_ pasteboard: NSPasteboard, dropped: Bool = false) -> Bool {
        let seen = pasteboard.changeCount, types = (pasteboard.types ?? []).map(\.rawValue), now = Date()
        if Shelf.isSecret(types) { return false } // never even read
        var text = pasteboard.string(forType: .string) ?? pasteboard.string(forType: .URL)
        if text == nil, !types.contains("public.png"), !types.contains("public.tiff") { text = pasteboard.data(forType: .html).flatMap(Shelf.words) }
        let kind = Shelf.kind(of: types, text: text)
        let files = kind == .files ? pasteboard.readObjects(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [URL] ?? [] : []
        let data = kind == .image ? pasteboard.data(forType: .png) ?? pasteboard.data(forType: .tiff) ?? pasteboard.data(forType: .rtfd).flatMap(Picture.attached) : nil
        guard pasteboard.changeCount == seen else { return false } // something newer came in between, maybe a password. The next look takes it.
        if kind == .text { add(.text(text ?? ""), at: now) }
        if let data { keep(.image(data), at: now) }
        let pictures = files.prefix(Shelf.pictures).map(Screenshots.plain).filter(Screenshots.isPicture)
        var kept = kind == .text || data != nil
        for (i, f) in pictures.enumerated() {
            let date = now.addingTimeInterval(-Double(i) / 1000) // keeps their order
            if !Screenshots.isPassing(f) { add(.file(f), at: date) } else if !dropped { keep(.file(f), at: date) } else {
                // The small preview of a new screenshot. macOS does not save it once it is dragged away, and may delete it right after the drop.
                if let ownFolder, Screenshots.save(f, in: ownFolder) { kept = true; continue }
                guard let d = try? Data(contentsOf: f), d.count <= 2 * Shelf.pictureBytes else { continue }
                keep(.image(d), at: date)
            }
            kept = true
        }
        return kept
    }

    /// Keeps the picture itself, as a PNG.
    private func keep(_ c: Shelf.Content, at date: Date) {
        work.async { [weak self] in
            guard let png = Picture.png(c) else { return }
            DispatchQueue.main.async { self?.add(.image(png), at: date) }
        }
    }

    private func add(_ c: Shelf.Content, at date: Date) {
        shelf.add(c, at: date)
        if isOpen { findPictures(); redraw() }
    }

    /// Reads the folder and makes the small pictures that are missing. Away from the main thread, because macOS may stop to ask first.
    private func findPictures() {
        if isSearching { return }
        isSearching = true
        read = folderChange
        let shelf = shelf, folder = folder(), all = ownFolder != nil, known = small
        folderWork.async { [weak self] in
            // A deleted file cannot be copied again.
            let gone = shelf.items.map(\.content).filter { if case .file(let f) = $0 { !FileManager.default.fileExists(atPath: f.path) } else { false } }
            var shelf = shelf
            gone.forEach { shelf.forget($0) }
            let found = Result { try Screenshots.newest(Shelf.pictures, in: folder, all: all) }, shots = (try? found.get()) ?? []
            var small: [String: (image: CGImage, changed: Date?)] = [:]
            for i in shelf.pictures(and: shots) {
                let changed = Screenshots.changed(i.content) // someone may have drawn on it
                if let k = known[i.key], k.changed == changed { small[i.key] = k } else if let s = autoreleasepool(invoking: { Picture.small(i.content) }) { small[i.key] = (s, changed) }
            }
            DispatchQueue.main.async {
                guard let self else { return }
                self.isSearching = false
                gone.forEach { self.shelf.forget($0) }
                let blocked = (try? found.get()) == nil
                defer { self.announce() }
                if gone.isEmpty, shots == self.shots, blocked == self.blocked, small.mapValues(\.changed) == self.small.mapValues(\.changed) { return }
                (self.shots, self.blocked, self.small) = (shots, blocked, small)
                self.redraw()
            }
        }
    }

    /// Says for a moment that a new screenshot was saved.
    private func announce() {
        guard let new = shots.first, new.date > announced, let picture = small[new.key]?.image, case .file(let f) = new.content else { return }
        announced = Date()
        if isOpen || !mayWatch() { return }
        rim.say("Saved in \(f.deletingLastPathComponent().lastPathComponent)", picture)
        quiet?.invalidate()
        quiet = .scheduledTimer(withTimeInterval: 2.4, repeats: false) { [weak self] _ in if self?.isOpen == false { self?.rim.show(.closed) } }
    }

    private var folderChange: Date? { (try? FileManager.default.attributesOfItem(atPath: folder().path))?[.modificationDate] as? Date }

    /// Reading a full Desktop every second would cost ten times as much. macOS marks a new screenshot a moment after saving it, so it looks again for 5 seconds.
    private var folderMoved: Bool {
        let change = folderChange
        return change != read || Date() < (change ?? .distantPast) + 5
    }
    private var isStale: Bool {
        blocked || folderMoved || shelf.pictures(and: shots).contains { small[$0.key] == nil }
    }

    // MARK: Handing out

    private func copy(_ i: Shelf.Item) {
        poll() // or a copy made a moment ago would be lost
        if case .text(let t) = i.content { return put(i) { $0.setString(t, forType: .string) } }
        let before = pasteboard.changeCount
        work.async { [weak self] in
            guard let png = Picture.png(i.content) else { return }
            DispatchQueue.main.async {
                if let self, self.pasteboard.changeCount == before { self.put(i) { $0.setData(png, forType: .png) } } // else something newer was copied
            }
        }
    }

    private func put(_ i: Shelf.Item, _ write: (NSPasteboard) -> Bool) {
        pasteboard.clearContents()
        guard write(pasteboard) else { return }
        seen = pasteboard.changeCount // it is on the board already
        copied = (i.key, Date() + 1.2)
        redraw()
    }

    func carry(_ i: Shelf.Item) -> NSPasteboardWriting? {
        switch i.content {
        case .text(let t): return t as NSString
        case .file(let f): return f as NSURL
        case .image(let png):
            let f = Self.outbox.appendingPathComponent("Copied picture \(Int(i.date.timeIntervalSinceReferenceDate * 1000)).png") // each its own, some apps only remember the name
            try? FileManager.default.createDirectory(at: Self.outbox, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
            return (try? png.write(to: f)) == nil ? nil : f as NSURL
        }
    }

    // MARK: Opening and closing

    /// Without a notch on any screen, for example with the lid closed, there is nothing to show.
    @objc private func findNotch() {
        place = NSScreen.screens.lazy.compactMap { s in
            Place(screen: s.frame, bar: max(s.safeAreaInsets.top.rounded(.up), s.frame.maxY - s.visibleFrame.maxY), left: s.auxiliaryTopLeftArea, right: s.auxiliaryTopRightArea)
        }.first
        close()
        guard let place else { rim.orderOut(nil); return sensor.orderOut(nil) }
        rim.place(place)
        if isOpen { rim.show(.open, animated: false) } // it stays open during a drag
        rim.orderFrontRegardless()
        // Whole points inside the notch, so it never lies on the menu bar.
        let n = place.notch, x = n.minX.rounded(.up)
        sensor.setFrame(CGRect(x: x, y: n.minY, width: n.maxX.rounded(.down) - x, height: n.height), display: true)
        sensor.orderFrontRegardless()
        board.setFrame(place.board(Board.size), display: false)
    }

    /// Is the mouse at the notch, or on the board if it shows?
    private var mouseInside: Bool {
        guard let place else { return false }
        var here = isOpen ? board.frame : place.near
        here.size.height += 10 // a mouse pushed against the top of the screen is on the edge, not inside
        return here.contains(mouse())
    }

    /// Waits a moment, so nothing opens when the mouse only crosses the notch, and nothing closes between the notch and the board.
    private func mouseCrossed() {
        settle?.invalidate()
        settle = .scheduledTimer(withTimeInterval: 0.12, repeats: false) { [weak self] _ in
            guard let self else { return }
            if self.mouseInside { self.open(); self.held = true } else if self.held { self.close() }
        }
    }

    private func open() {
        if isOpen || place == nil { return }
        isOpen = true
        held = mouseInside
        poll()
        findPictures()
        redraw()
        rim.show(.open)
        board.alphaValue = 0
        board.orderFrontRegardless()
        NSAnimationContext.runAnimationGroup { c in // the cards come once the shape is there
            c.duration = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion ? 0 : 0.35
            c.timingFunction = CAMediaTimingFunction(name: .easeIn)
            board.animator().alphaValue = 1
        }
        clock = .scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in self?.tick() }
    }

    private func close() {
        if !isOpen || isDragging { return }
        (isOpen, held, first, copied) = (false, false, 0, nil)
        for s in cards { s.aimed = false }
        clock?.invalidate()
        board.orderOut(nil)
        rim.show(.closed)
    }

    /// Once a second while the board is open.
    private func tick() {
        // In case macOS never said that the mouse left.
        if mouseInside { held = true } else if held { return close() }
        if isStale { findPictures() }
        if let c = copied, Date() > c.until { copied = nil; redraw() }
    }

    /// Two fingers or the wheel move the row by one card at a time.
    private func scroll(_ e: NSEvent) {
        if e.phase == .began { rolled = 0 }
        let step: CGFloat = e.hasPreciseScrollingDeltas ? 60 : 1
        rolled -= abs(e.scrollingDeltaX) > abs(e.scrollingDeltaY) ? e.scrollingDeltaX : e.scrollingDeltaY
        let n = Int(rolled / step)
        if n == 0 { return }
        rolled -= CGFloat(n) * step
        first += n
        redraw()
    }

    // MARK: Painting

    private func redraw() {
        let texts = row.map(\.isText)
        first = max(0, min(first, Board.last(texts: texts)))
        let places = Board.layout(texts: Array(texts.dropFirst(first)))
        let m = mouse(), here = CGPoint(x: m.x - board.frame.minX, y: board.frame.maxY - m.y)
        for (i, s) in cards.enumerated() {
            s.isHidden = i >= places.count
            if !s.isHidden { s.frame = places[i] }
            s.aimed = !s.isHidden && s.frame.contains(here) // a card can move under a still mouse
        }
        for s in [board.surface] + cards { s.needsDisplay = true }
    }

    private func paintBoard(_ pen: Pen) {
        pen.board(.init(first: first, count: row.count, last: Board.last(texts: row.map(\.isText)), note: blocked ? "Click here to let Quietscape see your screenshots." : row.isEmpty ? "Copy something or take a screenshot, and it waits here." : ""))
    }
}
