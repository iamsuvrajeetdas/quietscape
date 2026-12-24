import AppKit

/// The family style in code. Every wallpaper uses this grid, these two dots, this pen and this accent. STYLE.md explains it.
let cell: CGFloat = 8.5                     // one dot per cell, always in the middle of it
let smallDot: CGFloat = 0.82, bigDot: CGFloat = 1.4

func rgb(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: r / 255, green: g / 255, blue: b / 255, alpha: a)
}

let accent = rgb(222, 84, 104)              // scarves, umbrellas, berries
let chalk = rgb(214, 214, 208)              // line drawings in the top bar

/// The two dots everything is made of, drawn once and shared.
struct Dots {
    let small: CGImage, big: CGImage, ink: CGColor

    init(_ ink: CGColor, _ scale: CGFloat) {
        self.ink = ink
        small = image(cell, cell, scale) { $0.dot(cell / 2, cell / 2, smallDot, ink) }
        big = image(cell, cell, scale) { $0.dot(cell / 2, cell / 2, bigDot, ink) }
    }
}

func image(_ w: CGFloat, _ h: CGFloat, _ scale: CGFloat, _ draw: (CGContext) -> Void) -> CGImage {
    let g = CGContext(data: nil, width: max(1, Int((w * scale).rounded())), height: max(1, Int((h * scale).rounded())),
                      bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    g.scaleBy(x: scale, y: scale)
    draw(g)
    return g.makeImage()!
}

extension CGContext {
    func dot(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ color: CGColor) {
        setFillColor(color)
        fillEllipse(in: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r))
    }
}

/// A line drawing whose shape can be animated. One width for all top bar scenes; only a scarf or a flower may be 2.
func pen(_ color: CGColor, _ scale: CGFloat, width: CGFloat = 1.5) -> CAShapeLayer {
    let l = CAShapeLayer()
    l.strokeColor = color
    l.fillColor = nil
    l.lineWidth = width
    l.lineCap = .round
    l.lineJoin = .round
    l.contentsScale = scale
    return l
}

/// 0 before `a`, 1 after `b`, eased in between.
func ramp(_ t: Double, _ a: Double, _ b: Double) -> Double {
    let x = min(1, max(0, (t - a) / (b - a)))
    return x * x * (3 - 2 * x)
}

/// 0 up to `a`, rises to 1 halfway, back to 0 at `b`.
func bump(_ t: Double, _ a: Double, _ b: Double) -> Double {
    t <= a || t >= b ? 0 : sin((t - a) / (b - a) * .pi)
}
