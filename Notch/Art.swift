import AppKit

/// Where everything on the board is, measured from its top left corner.
enum Board {
    static let cols = 154, rows = 91, size = CGSize(width: 462, height: 273)
    static let pictures = (0..<5).map { CGRect(x: 24 + 84 * $0, y: 30, width: 78, height: 51) }
    static let texts = (0..<5).map { CGRect(x: 24, y: 123 + 27 * $0, width: 330, height: 27) }
    /// The picture inside its frame.
    static let inner = CGRect(x: 3, y: 3, width: 72, height: 45)
    static let line: CGFloat = 93
    static let cub = CGRect(x: 366, y: 213, width: 72, height: 57)
}

/// Draws in blocks. (0, 0) is the top left corner, as in the mockup.
struct Pen {
    let g: CGContext
    static let chalk = 0xd6d6d0, soft = 0x8c8c88, frame = 0x5a5a57, edge = 0x2e2e2d, black = 0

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

    // MARK: Letters

    /// Each letter is 3 blocks wide and 5 high. One digit is one row, and its bits are the blocks.
    private static let glyphs: [Character: String] = [
        "0": "75557", "1": "26227", "2": "71747", "3": "71717", "4": "55711", "5": "74717", "6": "74757", "7": "71111", "8": "75757", "9": "75717", " ": "00000",
        "C": "34443", "D": "65556", "E": "74647", "F": "74644", "I": "72227", "O": "25552", "P": "65644", "R": "65655", "S": "34216", "T": "72222", "U": "55557", "X": "55255"]
    private static func width(_ s: String) -> CGFloat { CGFloat(s.count * 4 - 1) * 2 }

    /// `x` is the left end, or the right end with `toLeft`.
    func text(_ x: CGFloat, _ y: CGFloat, _ s: String, _ color: Int, toLeft: Bool = false) {
        var x = toLeft ? x - Self.width(s) : x
        for c in s {
            for (j, r) in Self.glyphs[c]!.enumerated() { for i in 0..<3 where r.wholeNumberValue! & (4 >> i) != 0 { box(x + CGFloat(i) * 2, y + CGFloat(j) * 2, 2, 2, color) } }
            x += 8
        }
    }

    /// Words from outside can be in any language, so they use the system font.
    private func words(_ s: String, _ r: CGRect, white: CGFloat, size: CGFloat = 13) {
        let cut = NSMutableParagraphStyle()
        cut.lineBreakMode = .byTruncatingTail
        (s as NSString).draw(in: r, withAttributes: [.font: NSFont.systemFont(ofSize: size), .foregroundColor: NSColor(white: white, alpha: 1), .paragraphStyle: cut])
    }

    // MARK: The tiger cub

    private static let cub = ["..oo......", ".osso.....", ".oscoooooo", "..ooooosos", "..ooooooos", ".ssoeeoooo", ".oooeeoooo", ".sooeeoccc", ".sbbooccnn", "..bbcscccc",
                              "...cccssss", "....cccccc", "....oooccc", "...ssooccc", "...ooooccc", "...ssooocc", "...ooooooo", "..ooosooso", "..occoocco"]
        .map { $0 + $0.reversed() } // it is the same left and right
    private static let tails: [[(Int, Int, Character)]] = [
        [(18, 17, "o"), (19, 17, "s"), (20, 17, "o"), (21, 16, "o"), (22, 15, "s"), (22, 14, "o"), (22, 13, "o"), (23, 12, "s")],
        [(18, 17, "o"), (19, 17, "s"), (20, 17, "o"), (21, 16, "o"), (22, 15, "s"), (22, 14, "o"), (21, 13, "o"), (20, 12, "s")]]
    private static let fur: [Character: Int] = ["o": 0xeca33c, "s": 0x3f2716, "c": 0xfaead0, "n": 0xc4605a, "b": 0xf08a72, "e": 0x1e0c08, "E": 0xf5f5ee]

    func cub(tail: Int) {
        let b = Place.block
        func put(_ i: Int, _ j: Int, _ q: Character) { if let f = Self.fur[q] { box(CGFloat(i) * b, CGFloat(j) * b, b, b, f) } }
        for (j, r) in Self.cub.enumerated() { for (i, q) in r.enumerated() { put(i, j, q) } }
        put(5, 5, "E"); put(15, 5, "E") // the light in its eyes
        for (i, j, q) in Self.tails[tail % 2] { put(i, j, q) }
    }

    // MARK: The board and what lies on it

    /// What the board says about one of its two parts.
    struct Part { let first: Int, count: Int, note: String; var blocked = false }

    func board(pictures: Part, texts: Part) {
        let b = Place.block, w = Board.size.width
        for j in 0..<Board.rows {
            let n = CGFloat(max(0, j - Board.rows + 3)) * b, y = CGFloat(j) * b // the last two rows are shorter, for round corners
            box(n, y, w - 2 * n, b, Pen.black)
            box(n, y, b, b, Pen.edge)
            box(w - n - b, y, b, b, Pen.edge)
        }
        box(2 * b, Board.size.height - b, w - 4 * b, b, Pen.edge)
        for i in stride(from: 6, to: w - 6, by: 9) { box(i, Board.line, b, b, Pen.edge) }
        for (name, y, part, r) in [("PICTURES", 12, pictures, Board.pictures[0]), ("TEXTS", 105, texts, Board.texts[0])] as [(String, CGFloat, Part, CGRect)] {
            text(24, y, name, Pen.soft)
            if part.count > 5 { text(w - 24, y, "\(min(part.first + 5, part.count)) OF \(part.count)", Pen.soft, toLeft: true) } // there is more: scroll
            if part.count == 0 { words(part.note, CGRect(x: 24, y: r.minY + 3, width: 414, height: 40), white: 0.55) }
        }
        if pictures.blocked, pictures.count > 0 { words(pictures.note, CGRect(x: 100, y: 9, width: 338, height: 16), white: 0.72, size: 11) }
    }

    func picture(_ image: CGImage?, aimed: Bool, copied: Bool) {
        let r = Board.inner
        box(0, 0, r.width + 6, r.height + 6, aimed || copied ? Pen.chalk : Pen.frame)
        box(r.minX, r.minY, r.width, r.height, 0x141414)
        if let image {
            g.saveGState()
            g.translateBy(x: 0, y: r.minY + r.maxY); g.scaleBy(x: 1, y: -1) // pictures count from the bottom
            g.draw(image, in: r)
            g.restoreGState()
        }
        if copied {
            box(r.minX, r.maxY - 16, r.width, 16, Pen.black)
            text(r.midX - Self.width("COPIED") / 2, r.maxY - 13, "COPIED", Pen.chalk)
        }
    }

    func line(_ s: String, aimed: Bool, copied: Bool) {
        let r = Board.texts[0]
        box(0, r.height - 1.5, r.width, 1.5, Pen.edge)
        if aimed || copied { box(0, 5, 3, 15, Pen.chalk) }
        words(s, CGRect(x: 12, y: 4, width: r.width - (copied ? 66 : 12), height: 18), white: aimed || copied ? 1 : 0.72)
        if copied { text(r.width, 8, "COPIED", Pen.chalk, toLeft: true) }
    }
}
