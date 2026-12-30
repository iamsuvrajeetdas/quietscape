import AppKit

/// Where everything on the board is, measured from its top left corner, which is the top of the screen.
enum Board {
    static let size = CGSize(width: 500, height: 140)
    static let cards = (0..<5).map { CGRect(x: 20 + 94 * $0, y: 46, width: 84, height: 72) }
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
    private func words(_ s: String, _ r: CGRect, white: CGFloat, size: CGFloat, middle: Bool = false) {
        let style = NSMutableParagraphStyle()
        style.alignment = middle ? .center : .natural
        (s as NSString).draw(with: r, options: [.usesLineFragmentOrigin, .truncatesLastVisibleLine],
                             attributes: [.font: NSFont.systemFont(ofSize: size), .foregroundColor: NSColor(white: white, alpha: 1), .paragraphStyle: style])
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
    struct Row { let first: Int, count: Int; var note = "" }

    func board(_ row: Row) {
        let w = Board.size.width, all = Board.cards.count
        if row.count == 0 { words(row.note, CGRect(x: 60, y: 72, width: w - 120, height: 34), white: 0.6, size: 13, middle: true) } else if !row.note.isEmpty {
            words(row.note, CGRect(x: 20, y: 121, width: w - 40, height: 15), white: 0.72, size: 11, middle: true)
        } else if row.count > all { // there is more: scroll
            let long: CGFloat = 48, part = long * CGFloat(all) / CGFloat(row.count), x = (w - long) / 2
            box(x, 127, long, 2, 0x2e2e30)
            box(x + (long - part) * CGFloat(row.first) / CGFloat(row.count - all), 127, part, 2, 0x8c8c90)
        }
    }

    func picture(_ i: CGImage?, aimed: Bool, copied: Bool) { image(i, in: CGRect(origin: .zero, size: Board.cards[0].size), corner: 9); ring(aimed, copied) }

    func text(_ s: String, aimed: Bool, copied: Bool) {
        let c = Board.cards[0].size
        image(nil, in: CGRect(origin: .zero, size: c), corner: 9)
        words(s, CGRect(x: 9, y: 8, width: c.width - 18, height: c.height - 15), white: aimed ? 1 : 0.8, size: 11)
        ring(aimed, copied)
    }

    /// A line around the card under the mouse, and a word when it was copied.
    private func ring(_ aimed: Bool, _ copied: Bool) {
        let r = CGRect(origin: .zero, size: Board.cards[0].size)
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
