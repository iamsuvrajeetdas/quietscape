import AppKit

/// What every top bar scene uses: this pen, this accent and this easing. STYLE.md explains it.
func rgb(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: r / 255, green: g / 255, blue: b / 255, alpha: a)
}

let accent = rgb(222, 84, 104)              // scarves, umbrellas, berries
let chalk = rgb(214, 214, 208)              // line drawings in the top bar

func image(_ w: CGFloat, _ h: CGFloat, _ scale: CGFloat, _ draw: (CGContext) -> Void) -> CGImage {
    let g = CGContext(data: nil, width: max(1, Int((w * scale).rounded())), height: max(1, Int((h * scale).rounded())),
                      bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    g.scaleBy(x: scale, y: scale)
    draw(g)
    return g.makeImage()!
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
