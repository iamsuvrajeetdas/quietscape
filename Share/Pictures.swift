import AppKit

// Makes the app icon, and the picture with the numbers that people see in the README and in the disk image.
// Runs as a part of ./install.sh --dmg.

/// The app's own use on a MacBook Air M4 while the wallpaper plays, 2 x 24 seconds each, memory a few seconds after the start.
let stats: [(id: String, energy: String, memory: String, moves: String)] = [
    ("first-snow", "0.4 mW", "13 MB", "Falling snow"),
    ("blue-hour", "0.2 mW", "24 MB", "Falling snow"),
    ("amazon-canopy-rain", "0.4 mW", "12 MB", "Rain and a river"),
    ("amazon-after-rain", "0.2 mW", "15 MB", "The river"),
    ("rice-terraces", "0.2 mW", "20 MB", "Water in the fields"),
    ("rajasthan-noon", "0.2 mW", "14 MB", "The lake"),
    ("desert-dunes", "0.2 mW", "25 MB", "Blowing sand"),
]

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
func makeIcon(_ folder: String) {
    let whole = scene(snowVivid, CGSize(width: 1710, height: 1107), 1), cut = whole.cropping(to: CGRect(x: 558, y: 744, width: 288, height: 288))!
    for size in [16, 32, 128, 256, 512] { for scale in [1, 2] {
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

/// A black box that lists every wallpaper, on a white page. `top` leaves room for the icons in the disk image,
/// whose names Finder writes in black.
func makeStats(_ path: String, top: CGFloat, _ scale: CGFloat) {
    let columns: [(String, CGFloat)] = [("", 132), ("Wallpaper", 176), ("Style", 88), ("Energy", 88), ("Memory", 88), ("What moves", 156)]
    let edge: CGFloat = 16, row: CGFloat = 76, head: CGFloat = 40, wide = columns.reduce(0) { $0 + $1.1 }
    let high = head + row * CGFloat(themes.count) + 8, size = CGSize(width: wide + 2 * edge, height: top + high + 44)
    func text(_ s: String, _ x: CGFloat, _ y: CGFloat, _ color: NSColor, _ weight: NSFont.Weight = .regular, _ points: CGFloat = 13) {
        NSAttributedString(string: s, attributes: [.font: NSFont.systemFont(ofSize: points, weight: weight), .foregroundColor: color]).draw(at: CGPoint(x: x, y: y - points * 0.62))
    }
    // The dots of a vanilla one would vanish in a small picture, so that one shows a smaller screen.
    let small = themes.map { scene($0, $0.vivid ? CGSize(width: 1710, height: 1107) : CGSize(width: 340, height: 220), $0.vivid ? 1 : 2) }
    save(draw(size.width, size.height, scale) { c in
        c.setFillColor(.white)
        c.fill(CGRect(origin: .zero, size: size))
        let box = CGRect(x: edge, y: size.height - top - high, width: wide, height: high)
        c.setFillColor(.black)
        c.fill(box)
        c.interpolationQuality = .high
        var x = edge
        for (i, column) in columns.enumerated() {
            text(column.0, x + 12, box.maxY - head / 2, NSColor(white: 0.62, alpha: 1))
            for (j, t) in themes.enumerated() {
                let s = stats.first { $0.id == t.id }!, middle = box.maxY - head - row * (CGFloat(j) + 0.5)
                if i == 0 {
                    c.draw(small[j], in: CGRect(x: x + 16, y: middle - 32, width: 100, height: 64))
                    if j > 0 { c.move(to: CGPoint(x: edge + 16, y: middle + row / 2)); c.addLine(to: CGPoint(x: box.maxX - 16, y: middle + row / 2)) }
                } else { text([t.name, t.vivid ? "Vivid" : "Vanilla", s.energy, s.memory, s.moves][i - 1], x + 12, middle, .white, i == 1 ? .semibold : .regular) }
            }
            x += column.1
        }
        c.setStrokeColor(CGColor(gray: 0.22, alpha: 1))
        c.strokePath()
        text("What the app itself uses on a MacBook Air M4 while the wallpaper plays. It stands still while a window covers it.", edge, box.minY - 22, .black, .regular, 11)
        if top > 60 {
            text("Drag Quietscape to Applications, then open it there.", edge, size.height - 24, .black, .semibold)
            let y = size.height - 104, middle = size.width / 2 // an arrow from the app to the folder
            c.setStrokeColor(.black)
            c.setLineWidth(2)
            c.addLines(between: [CGPoint(x: middle - 34, y: y), CGPoint(x: middle + 34, y: y)])
            c.move(to: CGPoint(x: middle + 24, y: y + 9)); c.addLine(to: CGPoint(x: middle + 34, y: y)); c.addLine(to: CGPoint(x: middle + 24, y: y - 9))
            c.strokePath()
        }
    }, path)
    print(path, Int(size.width), Int(size.height))
}

let place = CommandLine.arguments[1]
makeIcon("\(place)/Icon.iconset")
makeStats("Share/stats.png", top: 16, 2)
makeStats("\(place)/back.png", top: 184, 1)
makeStats("\(place)/back@2x.png", top: 184, 2)
