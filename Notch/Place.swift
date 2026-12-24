import Foundation

/// Where the board goes, worked out from what macOS says about the notch. In screen coordinates.
struct Place: Equatable {
    static let block: CGFloat = 3
    let notch: CGRect

    /// `bar` is the height of the menu bar. `left` and `right` are its free parts beside the notch.
    init?(screen: CGRect, bar: CGFloat, left: CGRect?, right: CGRect?) {
        guard let left, let right, right.minX > left.maxX else { return nil }
        notch = CGRect(x: left.maxX, y: screen.maxY - bar, width: right.minX - left.maxX, height: bar)
    }

    /// The board hangs from the lower edge of the menu bar, in the middle of the notch.
    func board(_ size: CGSize) -> CGRect {
        CGRect(x: notch.midX - size.width / 2, y: notch.minY - size.height, width: size.width, height: size.height)
    }
}
