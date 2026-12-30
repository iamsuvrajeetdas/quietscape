import Foundation

/// Where the board goes, worked out from what macOS says about the notch. In screen coordinates.
struct Place: Equatable {
    let notch: CGRect

    /// `bar` is the height of the menu bar. `left` and `right` are its free parts beside the notch.
    init?(screen: CGRect, bar: CGFloat, left: CGRect?, right: CGRect?) {
        guard let left, let right, right.minX > left.maxX else { return nil }
        notch = CGRect(x: left.maxX, y: screen.maxY - bar, width: right.minX - left.maxX, height: bar)
    }

    /// The board grows out of the notch, so it starts at the top of the screen too.
    func board(_ size: CGSize) -> CGRect {
        CGRect(x: notch.midX - size.width / 2, y: notch.maxY - size.height, width: size.width, height: size.height)
    }

    /// The notch and a little room below it. Not beside it, because the menu bar is there.
    var near: CGRect { CGRect(x: notch.minX, y: notch.minY - Rim.near, width: notch.width, height: notch.height + Rim.near) }
}
