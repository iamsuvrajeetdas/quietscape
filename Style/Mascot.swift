import AppKit

/// A small character made of square blocks: a few ready-made pictures and a rule for which one to show.
struct Mascot {
    let size: CGSize
    let foot: CGFloat                       // where the feet are, measured from the picture's left edge
    let poses: (CGFloat) -> [CGImage]       // for a pixels-per-point scale
    let pose: (Int) -> Int                  // tick to picture

    private static let u: CGFloat = 3       // one block

    /// `art` holds one drawing per pose, top row first, with one letter per block. A dot is empty.
    init(_ art: [[String]], _ colors: [Character: CGColor], pose: @escaping (Int) -> Int) {
        let u = Mascot.u, w = CGFloat(art[0][0].count) * u, h = CGFloat(art[0].count) * u
        size = CGSize(width: w, height: h)
        foot = w / 2
        poses = { scale in
            art.map { rows in image(w, h, scale) { g in
                for (y, row) in rows.enumerated() { for (x, letter) in row.enumerated() where letter != "." {
                    g.setFillColor(colors[letter]!)
                    g.fill(CGRect(x: CGFloat(x) * u, y: h - CGFloat(y + 1) * u, width: u, height: u))
                } }
            } }
        }
        self.pose = pose
    }

    /// Replaces rows of a drawing, counted from the top.
    private static func change(_ art: [String], _ rows: [Int: String]) -> [String] { art.indices.map { rows[$0] ?? art[$0] } }

    /// An owl in a scarf. Every 12 seconds it looks left, then right. A blink now and then.
    static let owl: Mascot = {
        let ahead = [
            ".b........b.",
            ".bb.bbbb.bb.",
            ".bbbbbbbbbb.",
            ".bcccbbcccb.",
            ".bckcccckcb.",
            ".bcccoocccb.",
            "..bbboobbb..",
            ".ssssssssss.",
            "bbssccccccbb",
            "bbssdccdccbb",
            "bbccccdccdbb",
            ".bbccccccbb.",
            "...oo..oo..."]
        return Mascot([ahead, change(ahead, [4: ".bdddccdddb."]), change(ahead, [4: ".bkcccckccb."]), change(ahead, [4: ".bcckcccckb."])],
                      ["b": rgb(146, 108, 80), "d": rgb(98, 70, 54), "c": rgb(234, 218, 190), "k": rgb(24, 20, 24), "o": rgb(240, 176, 76), "s": accent]) { ticks in
            let t = ticks % 120
            if t == 12 || t == 13 || t == 74 || t == 75 { return 1 }
            return (24..<48).contains(t) ? 2 : (54..<72).contains(t) ? 3 : 0
        }
    }()
}
