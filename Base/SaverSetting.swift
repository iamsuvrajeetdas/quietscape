import Foundation

/// The Mac's own screen saver setting. All wallpapers share one screen saver, so it only has to point to Quietscape once.
/// macOS has no official way for an app to set this. The setting lives in a file that the system's wallpaper helper
/// reads when it starts, so we change that one value and restart the helper. If the file ever looks different
/// from what we know, we leave it alone, and the menu offers System Settings instead.
enum SaverSetting {
    static let store = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent("Library/Application Support/com.apple.wallpaper/Store/Index.plist")
    static let saver = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent("Library/Screen Savers/Quietscape.saver", isDirectory: false)
    /// The setting as it was the last time Quietscape was not in it.
    static let before = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent("Library/Application Support/Quietscape/before.plist")
    private static let provider = "com.apple.wallpaper.choice.screen-saver"

    /// True when every display and Space uses Quietscape.
    static func isQuietscape(in store: URL = store) -> Bool {
        guard let root = read(store) else { return false }
        let all = choices(root.filter { $0.key != "SystemDefault" }) // that part is only for displays added later
        return !all.isEmpty && all.allSatisfy(isQuietscape)
    }

    private static func isQuietscape(_ c: [String: Any]) -> Bool {
        guard c["Provider"] as? String == provider, let data = c["Configuration"] as? Data,
              let config = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: [String: String]] else { return false }
        return config["module"]?["relative"] == saver.absoluteString
    }

    /// Returns true when the file was changed and Quietscape is now the screen saver.
    static func useQuietscape(in store: URL = store, saver file: URL = saver, before: URL = before) -> Bool {
        guard FileManager.default.fileExists(atPath: file.path), let root = read(store),
              choices(root.filter { $0.key != "SystemDefault" }).contains(where: { !$0.isEmpty && !isQuietscape($0) }),
              let config = try? PropertyListSerialization.data(fromPropertyList: ["module": ["relative": saver.absoluteString]], format: .binary, options: 0),
              let data = try? PropertyListSerialization.data(fromPropertyList: changed(root, config), format: .binary, options: 0) else { return false }
        do {
            if !choices(root).contains(where: isQuietscape) {
                try FileManager.default.createDirectory(at: before.deletingLastPathComponent(), withIntermediateDirectories: true)
                try Data(contentsOf: store).write(to: before, options: .atomic)
            }
            try data.write(to: store, options: .atomic)
            return true
        } catch { return false }
    }

    /// Puts the old screen saver back wherever it is still Quietscape. A display or Space that is newer than
    /// the saved setting gets what all Spaces had. Returns true when the file was changed.
    /// The saved setting is deleted once nothing needs it any more.
    static func restore(in store: URL = store, from before: URL = before) -> Bool {
        defer { if let now = read(store), !choices(now).contains(where: isQuietscape) { try? FileManager.default.removeItem(at: before) } }
        guard let root = read(store), choices(root).contains(where: isQuietscape), let old = read(before) else { return false }
        let all = ["AllSpacesAndDisplays", "SystemDefault"].lazy.compactMap { (old[$0] as? [String: Any])?["Idle"] }.first
        func fixed(_ part: [String: Any], _ old: [String: Any]?) -> [String: Any] {
            var new = part
            for (key, value) in part { if let inner = value as? [String: Any] { new[key] = fixed(inner, old?[key] as? [String: Any]) } }
            if let c = choice(part), isQuietscape(c), let idle = old?["Idle"] ?? all { new["Idle"] = idle }
            return new
        }
        guard let data = try? PropertyListSerialization.data(fromPropertyList: fixed(root, old), format: .binary, options: 0) else { return false }
        return (try? data.write(to: store, options: .atomic)) != nil
    }

    /// macOS starts the helper again by itself.
    static func restartHelper() {
        _ = try? Process.run(URL(fileURLWithPath: "/usr/bin/killall"), arguments: ["WallpaperAgent"])
    }

    private static func read(_ store: URL) -> [String: Any]? {
        (try? Data(contentsOf: store)).flatMap { try? PropertyListSerialization.propertyList(from: $0, format: nil) as? [String: Any] }
    }

    /// The screen saver ("Idle") part of one display or Space.
    private static func choice(_ part: [String: Any]) -> [String: Any]? {
        (((part["Idle"] as? [String: Any])?["Content"] as? [String: Any])?["Choices"] as? [[String: Any]])?.first
    }

    private static func choices(_ part: [String: Any]) -> [[String: Any]] {
        if part["Type"] as? String == "linked" { return [[:]] } // here the screen saver is the Mac's own moving wallpaper. We leave that alone.
        return (choice(part).map { [$0] } ?? []) + part.values.compactMap { $0 as? [String: Any] }.flatMap(choices)
    }

    private static func changed(_ part: [String: Any], _ config: Data) -> [String: Any] {
        var part = part.mapValues { ($0 as? [String: Any]).map { changed($0, config) } ?? $0 }
        guard var new = choice(part), var idle = part["Idle"] as? [String: Any], var content = idle["Content"] as? [String: Any] else { return part }
        new["Provider"] = provider
        new["Configuration"] = config
        new["Files"] = [Any]()
        content["Choices"] = [new]
        idle["Content"] = content
        idle["LastSet"] = Date()
        part["Idle"] = idle
        return part
    }
}
