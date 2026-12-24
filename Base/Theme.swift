import AppKit

/// One complete wallpaper: its own scene, colors and mood, drawn in the family style (see STYLE.md).
/// The screen saver is the same picture without the top bar scene.
struct Theme {
    let id: String              // saved as the user's choice, so never rename it
    let name: String
    let icon: String            // SF Symbol shown in the menu bar
    let mood: String            // one short line shown under the name
    let ground: CGColor         // the background
    let ink: CGColor            // the only color dots may have; not used by a vivid one
    let animation: (Stage) -> Moving
    let mascot: Mascot?
    let bar: (CGSize, CGFloat) -> Burst // size of the free strip, pixels per point
    var vivid = false           // many colors in square pixels, instead of dots in one ink

    func stage(_ size: CGSize, scale: CGFloat, dock: CGFloat = 0) -> Stage {
        Stage(size: size, scale: scale, dock: dock, ground: ground, dots: Dots(ink, scale))
    }
}

/// The space a scene has to fill, in points. Rows count up from the bottom.
struct Stage {
    let size: CGSize, scale: CGFloat
    let dock: CGFloat           // height hidden behind the Dock
    let ground: CGColor, dots: Dots
    var cols: Int { Int((size.width / cell).rounded(.up)) }
    var rows: Int { Int((size.height / cell).rounded(.up)) }
    /// Grid column the character stands on.
    var stand: Int { min(cols - 1, max(2, cols * 81 / 100)) }
}

/// Anything that moves. `tick` runs ten times a second while the scene is visible, so slide layers in it and never redraw.
protocol Moving: AnyObject {
    var layer: CALayer { get }
    func tick()
    /// Ticks from one change to the next. The timer wakes the Mac only that often.
    var pace: Int { get }
    /// Height the character stands at. It may change from tick to tick.
    var ground: CGFloat { get }
    /// True when everything on screen is where it should be. Used by --check.
    var inStep: Bool { get }
}

extension Moving {
    var ground: CGFloat { 0 }
    var pace: Int { 1 }
    var inStep: Bool { true }
}

/// The chosen theme, kept in a small file because the screen saver cannot read the app's preferences.
enum Choice {
    // The screen saver's own home folder is a sandbox, so ask the system for the real one.
    private static let folder = URL(fileURLWithPath: String(cString: getpwuid(getuid()).pointee.pw_dir))
        .appendingPathComponent("Library/Application Support/Quietscape")

    static var isMade: Bool { FileManager.default.fileExists(atPath: folder.appendingPathComponent("theme").path) }

    static var theme: Theme {
        let id = try? String(contentsOf: folder.appendingPathComponent("theme"), encoding: .utf8)
        return themes.first { $0.id == id } ?? themes[0]
    }

    /// The notch board is on until someone switches it off.
    private static let noNotch = folder.appendingPathComponent("no-notch")
    static var notch: Bool { !FileManager.default.fileExists(atPath: noNotch.path) }

    static func save(notch: Bool) throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        if notch { if !self.notch { try FileManager.default.removeItem(at: noNotch) } } else { try Data().write(to: noNotch) }
    }

    /// Updates install themselves until someone switches that off.
    private static let noUpdates = folder.appendingPathComponent("no-updates")
    static var updates: Bool { !FileManager.default.fileExists(atPath: noUpdates.path) }

    static func save(updates: Bool) throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        if updates { if !self.updates { try FileManager.default.removeItem(at: noUpdates) } } else { try Data().write(to: noUpdates) }
    }

    static func save(_ theme: Theme) throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try theme.id.write(to: folder.appendingPathComponent("theme"), atomically: true, encoding: .utf8)
    }
}
