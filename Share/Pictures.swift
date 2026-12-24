import AppKit

// Makes the app icon, and the pictures for the README and the disk image.
// Runs as a part of ./install.sh --dmg.

func draw(_ w: CGFloat, _ h: CGFloat, _ scale: CGFloat, _ body: (CGContext) -> Void) -> CGImage {
    let c = CGContext(data: nil, width: Int(w * scale), height: Int(h * scale), bitsPerComponent: 8, bytesPerRow: 0,
                      space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    c.scaleBy(x: scale, y: scale)
    NSGraphicsContext.current = NSGraphicsContext(cgContext: c, flipped: false)
    body(c)
    return c.makeImage()!
}

func save(_ i: CGImage, _ path: String) { try! NSBitmapImageRep(cgImage: i).representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: path)) }

func scene(_ t: Theme, _ size: CGSize, _ scale: CGFloat) -> CGImage {
    let v = SceneView(theme: t, size: size, scale: scale)
    for _ in 0..<40 { v.tick() }
    return draw(size.width, size.height, scale) { v.layer!.render(in: $0) }
}

/// The monastery in the snow, cut from Snow Vivid.
let cut = scene(snowVivid, CGSize(width: 1710, height: 1107), 1).cropping(to: CGRect(x: 558, y: 744, width: 288, height: 288))!

func makeIcon(_ folder: String) {
    for size in [16, 32, 128, 256, 512] { for scale in [1, 2] where size * scale < 1024 { // 512 is as large as Finder normally shows it
        let side = CGFloat(size * scale), edge = side * 0.098
        save(draw(side, side, 1) { c in
            let box = CGRect(x: 0, y: 0, width: side, height: side).insetBy(dx: edge, dy: edge)
            c.addPath(CGPath(roundedRect: box, cornerWidth: box.width * 0.225, cornerHeight: box.width * 0.225, transform: nil))
            c.clip()
            c.interpolationQuality = side < 384 ? .high : .none
            c.draw(cut, in: box)
        }, "\(folder)/icon_\(size)x\(size)\(scale == 2 ? "@2x" : "").png")
    } }
}

func text(_ s: String, _ x: CGFloat, _ y: CGFloat, _ color: NSColor, _ weight: NSFont.Weight = .regular, _ points: CGFloat = 13) {
    NSAttributedString(string: s, attributes: [.font: NSFont.systemFont(ofSize: points, weight: weight), .foregroundColor: color]).draw(at: CGPoint(x: x, y: y - points * 0.62))
}

/// Every wallpaper with its name, two in a row. The dots of a vanilla one would vanish in a small picture, so that one shows a part of the screen.
func makeOverview(_ path: String) {
    let w: CGFloat = 400, h: CGFloat = 250, gap: CGFloat = 20, name: CGFloat = 34, rows = CGFloat((themes.count + 1) / 2)
    let parts = ["first-snow": CGPoint(x: 900, y: 40), "amazon-canopy-rain": CGPoint(x: 455, y: 120), "rain-rooftops": CGPoint(x: 330, y: 230)] // the lower left corner of that part
    let size = CGSize(width: 2 * w + 3 * gap, height: rows * (h + name + gap) + gap)
    let scenes = themes.map { scene($0, CGSize(width: 1710, height: 1107), $0.vivid ? 1 : 2) } // first, because drawing one takes over where text goes
    save(draw(size.width, size.height, 2) { c in
        c.addPath(CGPath(roundedRect: CGRect(origin: .zero, size: size), cornerWidth: 14, cornerHeight: 14, transform: nil))
        c.clip()
        c.setFillColor(CGColor(gray: 0.06, alpha: 1))
        c.fill(CGRect(origin: .zero, size: size))
        c.interpolationQuality = .high
        for (i, t) in themes.enumerated() {
            let box = CGRect(x: gap + CGFloat(i % 2) * (w + gap), y: size.height - CGFloat(i / 2 + 1) * (h + name + gap) + name, width: w, height: h)
            let part = parts[t.id].map { CGRect(x: $0.x * 2, y: (1107 - $0.y - 500) * 2, width: 1600, height: 1000) } ?? CGRect(x: 0, y: 19, width: 1710, height: 1069)
            c.draw(scenes[i].cropping(to: part)!, in: box)
            text(t.name, box.minX, box.minY - name / 2, .white, .medium, 14)
        }
    }, path)
}

let guide = CGSize(width: 240, height: 180)
let blue = NSColor(srgbRed: 0.04, green: 0.48, blue: 1, alpha: 1), ring = NSColor(srgbRed: 1, green: 0.33, blue: 0.16, alpha: 1)

/// One step of the install guide: a simple drawing of what macOS shows, with a ring around the place to click.
func drawStep(_ n: Int, _ c: CGContext, _ picks: [CGImage]) {
    func box(_ r: CGRect, _ color: NSColor, _ corner: CGFloat, line: NSColor? = nil, _ width: CGFloat = 1) {
        let p = CGPath(roundedRect: r, cornerWidth: corner, cornerHeight: corner, transform: nil)
        c.addPath(p); c.setFillColor(color.cgColor); c.fillPath()
        if let line { c.addPath(p); c.setStrokeColor(line.cgColor); c.setLineWidth(width); c.strokePath() }
    }
    func words(_ s: String, _ r: CGRect, _ points: CGFloat, _ weight: NSFont.Weight = .regular, _ color: NSColor = .black, _ side: NSTextAlignment = .left) {
        let style = NSMutableParagraphStyle(); style.alignment = side
        NSAttributedString(string: s, attributes: [.font: NSFont.systemFont(ofSize: points, weight: weight), .foregroundColor: color, .paragraphStyle: style]).draw(in: r)
    }
    func button(_ s: String, _ r: CGRect, click: Bool) {
        box(r, NSColor(white: 0.88, alpha: 1), r.height / 2)
        words(s, CGRect(x: r.minX, y: r.minY, width: r.width, height: r.height / 2 + 7), 10, .medium, click ? .black : NSColor(white: 0.5, alpha: 1), .center)
        if click { box(r.insetBy(dx: -4, dy: -4), .clear, r.height / 2 + 4, line: ring, 2.5) }
    }
    func icon(_ r: CGRect) {
        c.saveGState()
        c.addPath(CGPath(roundedRect: r, cornerWidth: r.width * 0.225, cornerHeight: r.width * 0.225, transform: nil)); c.clip()
        c.interpolationQuality = .high; c.draw(cut, in: r)
        c.restoreGState()
    }
    let edge = NSColor(white: 0.8, alpha: 1), soft = NSColor(white: 0.35, alpha: 1)
    box(CGRect(origin: .zero, size: guide), NSColor(white: 0.93, alpha: 1), 12)
    switch n {
    case 1:
        icon(CGRect(x: 24, y: 72, width: 60, height: 60))
        words("Quietscape", CGRect(x: 14, y: 44, width: 80, height: 18), 11, .regular, .black, .center)
        c.setStrokeColor(ring.cgColor); c.setLineWidth(3); c.setLineCap(.round); c.setLineJoin(.round)
        c.addLines(between: [CGPoint(x: 100, y: 102), CGPoint(x: 140, y: 102)]); c.addLines(between: [CGPoint(x: 131, y: 111), CGPoint(x: 140, y: 102), CGPoint(x: 131, y: 93)]); c.strokePath()
        let folder = NSColor(srgbRed: 0.36, green: 0.7, blue: 0.87, alpha: 1)
        box(CGRect(x: 154, y: 110, width: 28, height: 20), folder, 5); box(CGRect(x: 154, y: 76, width: 64, height: 46), folder, 6)
        words("A", CGRect(x: 154, y: 80, width: 64, height: 36), 26, .medium, NSColor(srgbRed: 0.2, green: 0.5, blue: 0.68, alpha: 1), .center)
        words("Applications", CGRect(x: 141, y: 44, width: 90, height: 18), 11, .regular, .black, .center)
    case 2:
        box(CGRect(x: 25, y: 18, width: 190, height: 144), .white, 14, line: edge)
        words("“Quietscape” Not Opened", CGRect(x: 38, y: 128, width: 170, height: 18), 12, .semibold)
        words("Apple could not verify “Quietscape” is free of malware that may harm your Mac or compromise your privacy.", CGRect(x: 38, y: 64, width: 166, height: 60), 10, .regular, soft)
        button("Done", CGRect(x: 40, y: 32, width: 72, height: 22), click: true)
        button("Move to Bin", CGRect(x: 126, y: 32, width: 76, height: 22), click: false)
    case 3:
        box(CGRect(x: 12, y: 16, width: 216, height: 148), .white, 10, line: edge)
        for (i, name) in ["General", "Appearance", "Privacy & Security", "Notifications"].enumerated() {
            let y = 130 - CGFloat(i) * 21
            if i == 2 { box(CGRect(x: 17, y: y - 1, width: 87, height: 18), blue, 5) }
            words(name, CGRect(x: 22, y: y, width: 90, height: 14), 8.5, i == 2 ? .medium : .regular, i == 2 ? .white : soft)
        }
        c.setFillColor(edge.cgColor); c.fill(CGRect(x: 109, y: 17, width: 1, height: 146))
        words("Security", CGRect(x: 118, y: 116, width: 100, height: 16), 11, .semibold)
        words("“Quietscape” was blocked to protect your Mac.", CGRect(x: 118, y: 68, width: 104, height: 42), 9, .regular, soft)
        button("Open Anyway", CGRect(x: 126, y: 36, width: 86, height: 22), click: true)
    case 4:
        box(CGRect(x: 35, y: 10, width: 170, height: 160), .white, 14, line: edge)
        words("Open “Quietscape”?", CGRect(x: 48, y: 138, width: 150, height: 18), 12, .semibold)
        words("Apple could not check it for malware.", CGRect(x: 48, y: 100, width: 146, height: 34), 10, .regular, soft)
        button("Open Anyway", CGRect(x: 52, y: 74, width: 136, height: 20), click: true)
        button("Move to Bin", CGRect(x: 52, y: 45, width: 136, height: 20), click: false)
        button("Done", CGRect(x: 52, y: 20, width: 136, height: 20), click: false)
    default:
        box(CGRect(x: 14, y: 14, width: 212, height: 152), NSColor(white: 0.12, alpha: 1), 10)
        c.interpolationQuality = .high
        for (i, p) in picks.prefix(4).enumerated() {
            let r = CGRect(x: 24 + CGFloat(i % 2) * 99, y: 88 - CGFloat(i / 2) * 65, width: 93, height: 58)
            c.draw(p, in: r)
            if i == 1 { box(r, .clear, 2, line: ring, 2.5) }
        }
    }
}

/// What you see when the disk image opens. It stays open while you install, so it also shows what to do when macOS blocks the app.
func makeBack(_ path: String, _ scale: CGFloat) {
    save(draw(800, 520, scale) { c in
        c.setFillColor(.white)
        c.fill(CGRect(x: 0, y: 0, width: 800, height: 520))
        func line(_ s: String, _ middle: CGFloat, _ y: CGFloat, _ weight: NSFont.Weight, _ points: CGFloat, _ gray: CGFloat = 0) {
            let wide = NSAttributedString(string: s, attributes: [.font: NSFont.systemFont(ofSize: points, weight: weight)]).size().width
            text(s, middle - wide / 2, y, NSColor(white: gray, alpha: 1), weight, points)
        }
        line("1. Drag Quietscape to Applications, then open it there", 400, 490, .semibold, 17)
        c.setLineWidth(2)
        c.addLines(between: [CGPoint(x: 366, y: 400), CGPoint(x: 434, y: 400)])
        c.move(to: CGPoint(x: 424, y: 409)); c.addLine(to: CGPoint(x: 434, y: 400)); c.addLine(to: CGPoint(x: 424, y: 391))
        c.strokePath()
        c.setFillColor(CGColor(gray: 0.88, alpha: 1)); c.fill(CGRect(x: 20, y: 302, width: 760, height: 1))
        line("macOS blocks it the first time. This is how you allow it:", 400, 278, .semibold, 15)
        let steps = [("2. Click Done", "Not Move to Bin or Move to Trash"), ("3. Click Open Anyway", "System Settings, Privacy & Security"), ("4. Click Open Anyway again", "Then type your Mac’s password")]
        for (i, s) in steps.enumerated() {
            let x = 20 + CGFloat(i) * 260
            c.saveGState(); c.translateBy(x: x, y: 74); drawStep(i + 2, c, []); c.restoreGState()
            line(s.0, x + 120, 52, .semibold, 13)
            line(s.1, x + 120, 32, .regular, 12, 0.35)
        }
    }, path)
}

let place = CommandLine.arguments[1]
makeIcon("\(place)/Icon.iconset")
makeOverview("\(place)/wallpapers.png")
makeBack("\(place)/back.png", 1)
makeBack("\(place)/back@2x.png", 2)
// The board with made-up copies.
let words = ["Can we move the call to 4 pm? I have the numbers ready by then.", "https://github.com/iamsuvrajeetdas/quietscape", "Milk, eggs, coffee", "The train leaves at 9:40 from platform 3", "Thank you, see you on Friday"]
let shots = [riceTerraces, desert, jodhpur, amazonVivid, snowVivid].map { scene($0, CGSize(width: 1710, height: 1069), 1) }
for n in 1...5 {
    save(draw(guide.width, guide.height, 3) { c in
        drawStep(n, c, [shots[0], shots[4], shots[2], shots[3]])
        c.setFillColor(ring.cgColor); c.fillEllipse(in: CGRect(x: 6, y: 146, width: 28, height: 28))
        let s = NSAttributedString(string: "\(n)", attributes: [.font: NSFont.systemFont(ofSize: 17, weight: .bold), .foregroundColor: NSColor.white]), size = s.size()
        s.draw(at: CGPoint(x: 20 - size.width / 2, y: 160 - size.height / 2))
    }, "Share/step\(n).png")
}
// The banner of the README: Jodhpur with the name in its evening sky.
save(draw(1710, 640, 1) { c in
    c.interpolationQuality = .none
    c.draw(shots[2].cropping(to: CGRect(x: 0, y: 0, width: 1710, height: 640))!, in: CGRect(x: 0, y: 0, width: 1710, height: 640))
    let s = NSAttributedString(string: "Quietscape", attributes: [.font: NSFont.systemFont(ofSize: 104, weight: .bold), .foregroundColor: NSColor.white])
    c.setShadow(offset: CGSize(width: 0, height: -3), blur: 18, color: CGColor(gray: 0, alpha: 0.55))
    s.draw(at: CGPoint(x: (1710 - s.size().width) / 2, y: 505))
}, "\(place)/banner.png")
save(Pen.picture(Board.size, scale: 2) { pen in
    func at(_ r: CGRect, _ paint: () -> Void) { pen.g.saveGState(); pen.g.translateBy(x: r.minX, y: r.minY); pen.g.clip(to: CGRect(origin: .zero, size: r.size)); paint(); pen.g.restoreGState() }
    pen.board(pictures: .init(first: 0, count: 5, note: ""), texts: .init(first: 0, count: 5, note: ""))
    at(Board.cub) { pen.cub(tail: 0) }
    for i in 0..<5 { at(Board.pictures[i]) { pen.picture(shots[i], aimed: false, copied: false) } }
    for i in 0..<5 { at(Board.texts[i]) { pen.line(words[i], aimed: i == 1, copied: false) } }
}!, "Share/notch.png")
