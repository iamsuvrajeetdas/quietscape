import AppKit
import ImageIO
import UniformTypeIdentifiers

/// `Quietscape --check [folder]` puts every theme through the same tests. With a folder it also saves
/// one picture of each theme and a moving picture of its top bar.
func checkThemes(savingTo folder: URL?) {
    checkSaverSetting()
    checkSetup()
    need(Set(themes.map(\.id)).count == themes.count, "two themes share an id")
    checkSnow()
    for theme in themes {
        for (w, h) in [(1, 200), (17, 200), (300, 40), (5120, 1440)] as [(CGFloat, CGFloat)] { // odd and very large displays
            let view = SceneView(theme: theme, size: CGSize(width: w, height: h), scale: 1, dock: 70)
            for _ in 0..<3_000 { autoreleasepool { view.tick() } } // 5 minutes
            need(view.inStep, "\(theme.name): something is out of place at \(w) x \(h)")
        }
        let strip = CGRect(x: 100, y: 270, width: 230, height: 33.5)
        let view = SceneView(theme: theme, size: CGSize(width: 500, height: 300), scale: 1, strip: strip)
        view.tick()
        let layers = count(view.layer!)
        for _ in 0..<30_000 { autoreleasepool { view.tick() } } // 50 minutes
        need(view.inStep, "\(theme.name): something is out of place")
        need(count(view.layer!) == layers, "\(theme.name): the number of layers keeps growing")

        let bar = theme.bar(strip.size, 2)
        for act in bar.acts.indices {
            bar.show(0, act: act)
            let start = picture(bar.layer, strip.size, 2, theme.ground)
            bar.show(bar.seconds, act: act)
            let change = difference(start, picture(bar.layer, strip.size, 2, theme.ground))
            need(change < 0.001, "\(theme.name): act \(act + 1) of the top bar does not end where it started (\(change))")
        }
        theme.vivid ? checkVivid(theme) : checkStyle(theme)
        if let folder { save(theme, bar, strip.size, folder) }
        print("ok: \(theme.name)")
    }
}

/// Like precondition, but an optimized build also says why it stopped.
private func need(_ ok: Bool, _ why: @autoclosure () -> String) { if !ok { fatalError(why()) } }

/// Uses made-up settings files in a temporary folder, never the Mac's own.
private func checkSaverSetting() {
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try! FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: folder) }
    let file = folder.appendingPathComponent("store.plist"), old = folder.appendingPathComponent("before.plist")
    func use(_ root: [String: Any]) -> Bool {
        try! PropertyListSerialization.data(fromPropertyList: root, format: .binary, options: 0).write(to: file)
        return SaverSetting.useQuietscape(in: file, saver: folder, before: old)
    }
    let picture: [String: Any] = ["Content": ["Choices": [["Provider": "a", "Configuration": Data([1]), "Files": [String]()]], "Shuffle": "$null"]]
    let part: [String: Any] = ["Desktop": picture, "Idle": picture, "Type": "individual"], linked: [String: Any] = ["Linked": picture, "Type": "linked"]

    need(use(["AllSpacesAndDisplays": part, "SystemDefault": part, "Displays": ["one": part], "Spaces": ["two": ["Default": part]]]), "screen saver setting: not changed")
    need(SaverSetting.isQuietscape(in: file), "screen saver setting: a display or Space was missed")
    need(!SaverSetting.useQuietscape(in: file, saver: folder, before: old), "screen saver setting: changed again without need")
    let after = try! PropertyListSerialization.propertyList(from: Data(contentsOf: file), format: nil) as! [String: [String: Any]]
    need(NSDictionary(dictionary: after["AllSpacesAndDisplays"]!["Desktop"] as! [String: Any]).isEqual(to: picture), "screen saver setting: the desktop picture changed")
    need(!use(["AllSpacesAndDisplays": linked, "SystemDefault": part]), "screen saver setting: touched a file it cannot fix")
    need(use(["AllSpacesAndDisplays": part, "Displays": ["one": linked]]), "screen saver setting: not changed next to a linked display")
    need(!SaverSetting.isQuietscape(in: file), "screen saver setting: a linked display counts as Quietscape, so the menu would not offer help")
    need(!SaverSetting.useQuietscape(in: file, saver: folder, before: old), "screen saver setting: changed again next to a linked display")
    try! Data("junk".utf8).write(to: file)
    need(!SaverSetting.useQuietscape(in: file, saver: folder, before: old), "screen saver setting: touched an unknown file")
    need(!SaverSetting.restore(in: file, from: old), "screen saver setting: put back into an unknown file")

    // Putting it back: the old value where there was one, and the value of all Spaces for a Space that is new.
    try! FileManager.default.removeItem(at: old)
    var mine = picture
    mine["Content"] = ["Choices": [["Provider": "mine", "Configuration": Data([2]), "Files": [String]()]], "Shuffle": "$null"]
    let own: [String: Any] = ["Desktop": picture, "Idle": mine, "Type": "individual"], first: [String: Any] = ["AllSpacesAndDisplays": part, "Displays": ["one": own]]
    need(use(first), "screen saver setting: not changed")
    var grown = try! PropertyListSerialization.propertyList(from: Data(contentsOf: file), format: nil) as! [String: Any]
    grown["Spaces"] = ["new": ["Default": grown["AllSpacesAndDisplays"]!]]
    try! PropertyListSerialization.data(fromPropertyList: grown, format: .binary, options: 0).write(to: file)
    need(SaverSetting.restore(in: file, from: old), "screen saver setting: not put back")
    var wanted = first
    wanted["Spaces"] = ["new": ["Default": part]]
    let back = try! PropertyListSerialization.propertyList(from: Data(contentsOf: file), format: nil) as! [String: Any]
    need(NSDictionary(dictionary: back).isEqual(to: wanted), "screen saver setting: something else came back")
    need(!FileManager.default.fileExists(atPath: old.path), "screen saver setting: the saved one stayed behind")

    // Someone picks another screen saver in between, all displays are linked, and only the default for new displays knows a screen saver.
    need(use(["Displays": ["one": part]]) && use(["AllSpacesAndDisplays": linked, "SystemDefault": own, "Displays": ["one": own]]), "screen saver setting: not changed")
    grown = try! PropertyListSerialization.propertyList(from: Data(contentsOf: file), format: nil) as! [String: Any]
    grown["Displays"] = ["new": (grown["Displays"] as! [String: Any])["one"]!]
    try! PropertyListSerialization.data(fromPropertyList: grown, format: .binary, options: 0).write(to: file)
    need(SaverSetting.restore(in: file, from: old), "screen saver setting: not put back")
    let last = try! PropertyListSerialization.propertyList(from: Data(contentsOf: file), format: nil) as! [String: Any]
    need(NSDictionary(dictionary: last["Displays"] as! [String: Any]).isEqual(to: ["new": own]), "screen saver setting: an older one came back")
    print("ok: screen saver setting")
}

/// Installs a made-up app into a made-up home folder, and removes it again.
private func checkSetup() {
    let fm = FileManager.default, home = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString), app = home.appendingPathComponent("Quietscape.app")
    defer { try? fm.removeItem(at: home) }
    func write(_ text: String, _ path: String) {
        let f = home.appendingPathComponent(path)
        try! fm.createDirectory(at: f.deletingLastPathComponent(), withIntermediateDirectories: true)
        try! Data(text.utf8).write(to: f)
    }
    func has(_ path: String) -> String? { try? String(contentsOf: home.appendingPathComponent(path), encoding: .utf8) }
    let saver = "Library/Screen Savers/Quietscape.saver/code", agent = "Library/LaunchAgents/\(Setup.id).plist", other = "Library/Application Support/Quietscape/other"
    write("app", "Quietscape.app/Contents/MacOS/Quietscape")
    write("one", "Quietscape.app/Contents/PlugIns/Quietscape.saver/code")
    try! Setup.run(home: home, app: app)
    need(has(saver) == "one" && has(agent)?.contains(app.path) == true, "setup: something is missing")
    write("two", "Quietscape.app/Contents/PlugIns/Quietscape.saver/code")
    write(has(agent)! + "<!-- mine -->", agent)
    try! Setup.run(home: home, app: app)
    need(has(saver) == "two", "setup: the screen saver was not updated")
    need(has(agent)?.contains("mine") == true, "setup: changed a login file that works")
    try! fm.moveItem(at: app, to: home.appendingPathComponent("Moved.app"))
    try! Setup.run(home: home, app: home.appendingPathComponent("Moved.app"))
    need(has(agent)?.contains("Moved.app") == true, "setup: the login file still points to the old place")
    write("theirs", other)
    write("x", "Library/Application Support/Quietscape/theme")
    write("", "Library/Application Support/Quietscape/no-notch")
    write("", "Library/Application Support/Quietscape/no-updates")
    write("saved", "Library/Application Support/Quietscape/before.plist")
    Setup.remove(home: home)
    need(has(saver) == nil && has(agent) == nil && has("Library/Application Support/Quietscape/theme") == nil && has("Library/Application Support/Quietscape/no-notch") == nil && has("Library/Application Support/Quietscape/no-updates") == nil, "setup: something stayed behind")
    need(has(other) == "theirs", "setup: removed a file of another app")
    need(has("Library/Application Support/Quietscape/before.plist") == "saved", "setup: threw away a screen saver setting that was not put back")
    print("ok: setup and removal")
}

private func checkSnow() {
    var snow = Snow(cols: 202, rows: 131, land: (0..<202).map { $0 / 8 })
    let count = snow.flakes.count
    for _ in 0..<50_000 { // about 80 minutes of snow
        _ = snow.step()
        need(snow.flakes.count == count, "flakes were lost")
        need(snow.flakes.allSatisfy { (0..<snow.cols).contains($0.col) && (snow.land[$0.col]..<snow.rows).contains($0.row) }, "a flake left the sky")
    }
    for (w, h) in [(1, 1), (40, 20), (700, 400)] { var s = Snow(cols: w, rows: h, land: Array(repeating: h / 3, count: w)); for _ in 0..<500 { _ = s.step() } }
}

/// Measures one frame against STYLE.md, so every wallpaper keeps the family look.
private func checkStyle(_ theme: Theme) {
    func fail(_ why: String) -> Never { fatalError("\(theme.name) breaks the family style: \(why)") }
    func light(_ c: [Double]) -> Double { // brightness as the eye sees it, 0 to 1
        zip(c, [0.2126, 0.7152, 0.0722]).reduce(0) { $0 + pow(($1.0 / 255 + 0.055) / 1.055, 2.4) * $1.1 }
    }
    let ground = theme.ground.components!.prefix(3).map { Double($0) * 255 }, ink = theme.ink.components!.prefix(3).map { Double($0) * 255 }
    if !(18...48).contains(ground.max()!) { fail("the ground must be dark, with its brightest channel from 18 to 48") }
    let contrast = (light(ink) + 0.05) / (light(ground) + 0.05)
    if !(2.6...4.2).contains(contrast) { fail(String(format: "dot contrast is %.1f, it must be 2.6 to 4.2", contrast)) }

    let size = CGSize(width: 1710, height: 1107), scale = 2
    let view = SceneView(theme: theme, size: size, scale: CGFloat(scale))
    var ticks = 0
    for moment in [1, 300, 307, 331] { // several moments, so movement between cells shows up too
        while ticks < moment { view.tick(); ticks += 1 }
        let shot = picture(view.layer!, size, CGFloat(scale), theme.ground), data = shot.dataProvider!.data! as Data
        let mascot = view.mascotFrame.insetBy(dx: -1, dy: -1) // the character has its own colors
        let cols = Int(size.width / cell) + 1
        var lit = 0, sky = 0, foot = 0, offGrid = 0, offColor = 0
        var dots: [Int: (sum: Double, peak: Double)] = [:] // light in each cell
        for y in 0..<shot.height {
            for x in 0..<shot.width {
                let i = y * shot.bytesPerRow + x * 4, p = [Double(data[i]), Double(data[i + 1]), Double(data[i + 2])]
                guard zip(p, ground).contains(where: { abs($0 - $1) > 3 }) else { continue }
                let at = CGPoint(x: (CGFloat(x) + 0.5) / CGFloat(scale), y: (CGFloat(shot.height - y) - 0.5) / CGFloat(scale))
                if mascot.contains(at) { continue }
                // Every dot pixel must be a blend of the ground and the ink. `k` is the share of ink.
                let k = zip(p, zip(ground, ink)).reduce(0.0) { $0 + ($1.0 - $1.1.0) * ($1.1.1 - $1.1.0) } / zip(ground, ink).reduce(0.0) { $0 + ($1.1 - $1.0) * ($1.1 - $1.0) }
                lit += 1
                if k < -0.05 || k > 1.05 || zip(p, zip(ground, ink)).contains(where: { abs($0 - ($1.0 + ($1.1 - $1.0) * k)) > 8 }) { offColor += 1 }
                if y < shot.height / 2 { sky += 1 } else if y > shot.height * 3 / 4 { foot += 1 }
                let c = (at.x / cell).rounded(.down), r = (at.y / cell).rounded(.down)
                if hypot(at.x / cell - c - 0.5, at.y / cell - r - 0.5) * cell > bigDot + 0.6 { offGrid += 1 }
                let old = dots[Int(r) * cols + Int(c)] ?? (0, 0)
                dots[Int(r) * cols + Int(c)] = (old.sum + k, max(old.peak, k))
            }
        }
        let all = Double(shot.width * shot.height), light = Double(max(1, lit))
        if Double(offGrid) / light > 0.01 { fail("\(offGrid * 100 / lit)% of the light is off the \(cell) point grid") }
        if Double(offColor) / light > 0.01 { fail("\(offColor * 100 / lit)% of the light is not in the ink color") }
        // Light divided by its peak gives the area of the dot, however faded it is.
        let sizes = [smallDot, bigDot].map { Double.pi * Double($0 * $0) }
        let odd = dots.values.filter { d in !sizes.contains { abs(d.sum / d.peak / Double(scale * scale) / $0 - 1) < 0.3 } }.count
        if Double(odd) / Double(max(1, dots.count)) > 0.02 { fail("\(odd * 100 / dots.count)% of the dots are neither small nor big") }
        let calm = Double(sky) / (all / 2), weight = Double(foot) / (all / 4)
        if sky == 0 { fail("the upper half is empty, it needs a few dots") }
        if calm > 0.016 { fail(String(format: "the upper half is %.1f%% lit, it must stay under 1.6%%", calm * 100)) }
        if weight < calm * 3 { fail("the weight must sit at the bottom") }
        if light / all > 0.04 { fail(String(format: "%.1f%% of the screen is lit, it must stay under 4%%", light / all * 100)) }
        if moment == 331 { print(String(format: "style: %@ contrast %.1f, sky %.2f%% lit, bottom %.2f%% lit, all %.2f%% lit, odd dots %.2f%%", theme.name, contrast, calm * 100, weight * 100, light / all * 100, Double(odd) / Double(dots.count) * 100)) }
    }
}

/// The same for the vivid style: square pixels, a limited set of colors, and one thing that moves a little.
private func checkVivid(_ theme: Theme) {
    func fail(_ why: String) -> Never { fatalError("\(theme.name) breaks the vivid style: \(why)") }
    let size = CGSize(width: 1710, height: 1107), side = 3, view = SceneView(theme: theme, size: size, scale: 1)
    func shot() -> [UInt32] { // one value for each square pixel
        let i = picture(view.layer!, size, 1, theme.ground), d = i.dataProvider!.data! as Data
        return d.withUnsafeBytes { raw in
            let row = i.bytesPerRow / 4, p = raw.bindMemory(to: UInt32.self)
            return (0..<i.height / side).flatMap { y in (0..<i.width / side).map { x in
                let c = p[y * side * row + x * side]
                for n in 0..<side * side where p[(y * side + n / side) * row + x * side + n % side] != c { fail("a pixel is not a \(side) point square") }
                return c
            } }
        }
    }
    func parts(_ c: UInt32) -> [Int] { [0, 8, 16].map { Int(c >> $0 & 255) } }
    let first = shot(), cols = Int(size.width) / side, rows = first.count / cols
    var last = first, moved = Set<Int>(), busiest = 0, colors = Set(first)
    for _ in 0..<30 { // one cycle
        view.tick()
        let next = shot(), changed = next.indices.filter { next[$0] != last[$0] }
        for i in changed where zip(parts(next[i]), parts(last[i])).contains(where: { abs($0 - $1) > 48 }) { fail("a color jumps too far in one step") }
        moved.formUnion(changed); busiest = max(busiest, changed.count); colors.formUnion(next); last = next
    }
    if last != first { fail("the movement does not repeat every 3 seconds") }
    let share = Double(moved.count) / Double(first.count), step = Double(busiest) / Double(first.count)
    if !(0.01...0.25).contains(share) { fail(String(format: "%.1f%% of the picture moves, it must be 1 to 25%%", share * 100)) }
    if step > share * 0.3 { fail(String(format: "%.0f%% of the moving part changes at once, it must stay under 30%% or it blinks", step / share * 100)) }
    if !(24...96).contains(colors.count) { fail("it has \(colors.count) colors, it must have 24 to 96") }
    func light(_ part: ArraySlice<UInt32>) -> Double { Double(part.reduce(0) { $0 + parts($1).reduce(0, +) }) / Double(part.count) }
    let near = light(first[(rows * 19 / 20 * cols)...]), middle = light(first[(rows / 3 * cols)..<(rows * 2 / 3 * cols)])
    if near > middle * 0.5 { fail("the near edge at the bottom must be much darker than the middle") }
    print(String(format: "vivid: %@ %d colors, %.1f%% moves, %.1f%% at once", theme.name, colors.count, share * 100, step * 100))
}

private func count(_ l: CALayer) -> Int { 1 + (l.sublayers ?? []).reduce(0) { $0 + count($1) } }

private func picture(_ l: CALayer, _ size: CGSize, _ scale: CGFloat, _ background: CGColor) -> CGImage {
    image(size.width, size.height, scale) { g in
        g.setFillColor(background)
        g.fill(CGRect(origin: .zero, size: size))
        g.interpolationQuality = .none // like .nearest on screen
        l.render(in: g)
    }
}

/// Share of pixels that differ clearly.
private func difference(_ a: CGImage, _ b: CGImage) -> Double {
    let p = a.dataProvider!.data! as Data, q = b.dataProvider!.data! as Data
    return Double(zip(p, q).lazy.filter { abs(Int($0) - Int($1)) > 24 }.count) / Double(p.count)
}

private func save(_ theme: Theme, _ bar: Burst, _ strip: CGSize, _ folder: URL) {
    let size = CGSize(width: 1710, height: 1107)
    let view = SceneView(theme: theme, size: size, scale: 2, strip: CGRect(x: 524, y: 1073.5, width: 230, height: 33.5))
    for _ in 0..<330 { view.tick() }
    write([picture(view.layer!, size, 2, theme.ground)], .png, folder.appendingPathComponent("\(theme.id).png"))
    let frames = bar.acts.indices.flatMap { act in
        stride(from: 0, through: bar.seconds + 0.6, by: 1 / 15).map { t -> CGImage in
            bar.show(min(t, bar.seconds), act: act)
            return picture(bar.layer, strip, 4, theme.ground)
        }
    }
    write(frames, .gif, folder.appendingPathComponent("\(theme.id)-bar.gif"))
}

private func write(_ frames: [CGImage], _ type: UTType, _ url: URL) {
    let out = CGImageDestinationCreateWithURL(url as CFURL, type.identifier as CFString, frames.count, nil)
    need(out != nil, "could not write to \(url.path)")
    CGImageDestinationSetProperties(out!, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0]] as CFDictionary)
    for f in frames { CGImageDestinationAddImage(out!, f, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFDelayTime: 1.0 / 15]] as CFDictionary) }
    need(CGImageDestinationFinalize(out!), "could not save \(url.path)")
}
