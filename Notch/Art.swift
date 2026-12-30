import AppKit

/// Where everything on the board is, measured from its top left corner, which is the top of the screen.
enum Board {
    static let size = CGSize(width: 500, height: 140)
    static let cards = (0..<5).map { CGRect(x: 20 + 94 * $0, y: 46, width: 84, height: 72) }
    /// Where the first cards of a row go. A text needs two places, because its words would break in one. If the next text does not fit, those that do share the rest.
    static func layout(texts: [Bool]) -> [CGRect] {
        var places = 0
        let shown = texts.prefix { places += $0 ? 2 : 1; return places <= cards.count }
        let used = shown.reduce(0) { $0 + ($1 ? 2 : 1) }, wide = shown.filter { $0 }.count, step = cards[1].minX - cards[0].minX
        let more = shown.count < texts.count && wide > 0 ? CGFloat(cards.count - used) * step / CGFloat(wide) : 0
        var x = cards[0].minX
        return shown.map { text in
            let r = CGRect(x: x, y: cards[0].minY, width: cards[0].width + (text ? step + more : 0), height: cards[0].height)
            x = r.maxX + step - cards[0].width
            return r
        }
    }
    /// How far a row can scroll: the first card when the last one shows.
    static func last(texts: [Bool]) -> Int {
        var places = 0
        return texts.count - texts.reversed().prefix { places += $0 ? 2 : 1; return places <= cards.count }.count
    }
    /// The shape for the message about a new screenshot.
    static let saved = CGSize(width: 250, height: 88)
}

/// Draws with (0, 0) at the top left corner.
struct Pen {
    let g: CGContext
    static let card = 0x1b1b1f

    func box(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ color: Int) {
        g.setFillColor(CGColor(srgbRed: CGFloat(color >> 16) / 255, green: CGFloat(color >> 8 & 255) / 255, blue: CGFloat(color & 255) / 255, alpha: 1))
        g.fill(CGRect(x: x, y: y, width: w, height: h))
    }

    /// Runs `paint` on a clear picture, with (0, 0) at the top left.
    static func picture(_ size: CGSize, scale: CGFloat, _ paint: (Pen) -> Void) -> CGImage? {
        guard let g = CGContext(data: nil, width: Int(size.width * scale), height: Int(size.height * scale), bitsPerComponent: 8, bytesPerRow: 0,
                                space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue) else { return nil }
        g.translateBy(x: 0, y: size.height * scale)
        g.scaleBy(x: scale, y: -scale)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(cgContext: g, flipped: true)
        paint(Pen(g: g))
        NSGraphicsContext.restoreGraphicsState()
        return g.makeImage()
    }

    /// Words can be in any language, so they use the system font. What does not fit ends in dots.
    private func words(_ s: String, _ r: CGRect, white: CGFloat, size: CGFloat, weight: NSFont.Weight = .regular, middle: Bool = false, keepsEnd: Bool = false) {
        let style = NSMutableParagraphStyle()
        style.alignment = middle ? .center : .natural
        if keepsEnd { style.lineBreakMode = .byTruncatingHead }
        (s as NSString).draw(with: r, options: [.usesLineFragmentOrigin, .truncatesLastVisibleLine],
                             attributes: [.font: NSFont.systemFont(ofSize: size, weight: weight), .foregroundColor: NSColor(white: white, alpha: 1), .paragraphStyle: style])
    }

    private func image(_ i: CGImage?, in r: CGRect, corner: CGFloat) {
        g.saveGState()
        g.addPath(CGPath(roundedRect: r, cornerWidth: corner, cornerHeight: corner, transform: nil))
        g.clip()
        box(r.minX, r.minY, r.width, r.height, Pen.card)
        if let i {
            let k = max(r.width / CGFloat(i.width), r.height / CGFloat(i.height)), w = CGFloat(i.width) * k, h = CGFloat(i.height) * k
            g.translateBy(x: 0, y: r.minY + r.maxY); g.scaleBy(x: 1, y: -1) // pictures count from the bottom
            g.draw(i, in: CGRect(x: r.midX - w / 2, y: r.midY - h / 2, width: w, height: h))
        }
        g.restoreGState()
    }

    // MARK: The board and what lies on it

    /// What the board says around its cards.
    struct Row { let first: Int, count: Int; var last = 0, note = "" }

    func board(_ row: Row) {
        let w = Board.size.width
        if row.count == 0 { words(row.note, CGRect(x: 60, y: 72, width: w - 120, height: 34), white: 0.6, size: 13, middle: true) } else if !row.note.isEmpty {
            words(row.note, CGRect(x: 20, y: 121, width: w - 40, height: 15), white: 0.72, size: 11, middle: true)
        } else if row.last > 0 { // there is more: scroll
            let long: CGFloat = 48, part = long * CGFloat(row.count - row.last) / CGFloat(row.count), x = (w - long) / 2
            box(x, 127, long, 2, 0x2e2e30)
            box(x + (long - part) * CGFloat(row.first) / CGFloat(row.last), 127, part, 2, 0x8c8c90)
        }
    }

    func picture(_ i: CGImage?, aimed: Bool, copied: Bool) { image(i, in: CGRect(origin: .zero, size: Board.cards[0].size), corner: 9); ring(Board.cards[0].size, aimed, copied) }

    /// The words start at the left and stand in the middle of the height. A link shows its site first.
    func text(_ s: String, size c: CGSize, aimed: Bool, copied: Bool) {
        image(nil, in: CGRect(origin: .zero, size: c), corner: 9)
        let w = c.width - 24, white: CGFloat = aimed ? 1 : 0.88
        func height(_ s: String, _ size: CGFloat, lines: CGFloat) -> CGFloat {
            let font = NSFont.systemFont(ofSize: size), line = ("A" as NSString).size(withAttributes: [.font: font]).height
            return min(lines * line, (s as NSString).boundingRect(with: CGSize(width: w, height: 500), options: .usesLineFragmentOrigin, attributes: [.font: font]).height).rounded(.up)
        }
        if let (site, rest) = Shelf.link(s) {
            let below = rest.isEmpty ? 0 : height(rest, 11, lines: 2) + 3, y = ((c.height - 16 - below) / 2).rounded()
            words(site, CGRect(x: 12, y: y, width: w, height: 16), white: white, size: 13, weight: .semibold, keepsEnd: true) // the end of a site says whose it is
            words(rest, CGRect(x: 12, y: y + 19, width: w, height: max(0, below - 3)), white: 0.6, size: 11)
        } else {
            let h = height(s, 13, lines: 3)
            words(s, CGRect(x: 12, y: ((c.height - h) / 2).rounded(), width: w, height: h), white: white, size: 13)
        }
        ring(c, aimed, copied)
    }

    /// A line around the card under the mouse, and a word when it was copied.
    private func ring(_ size: CGSize, _ aimed: Bool, _ copied: Bool) {
        let r = CGRect(origin: .zero, size: size)
        if copied {
            g.addPath(CGPath(roundedRect: r, cornerWidth: 9, cornerHeight: 9, transform: nil))
            g.setFillColor(CGColor(gray: 0, alpha: 0.72)); g.fillPath()
            words("Copied", CGRect(x: 0, y: 28, width: r.width, height: 17), white: 1, size: 12, middle: true)
        }
        guard aimed || copied else { return }
        g.addPath(CGPath(roundedRect: r.insetBy(dx: 0.75, dy: 0.75), cornerWidth: 8.25, cornerHeight: 8.25, transform: nil))
        g.setStrokeColor(CGColor(gray: 0.84, alpha: 1)); g.setLineWidth(1.5); g.strokePath()
    }

    func saved(_ s: String, _ picture: CGImage?) {
        image(picture, in: CGRect(x: 18, y: 42, width: 48, height: 32), corner: 6)
        words(s, CGRect(x: 78, y: 50, width: Board.saved.width - 92, height: 17), white: 0.86, size: 13)
    }
}
