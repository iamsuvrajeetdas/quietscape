import Foundation

/// Lets the app install and remove itself, so dragging it to Applications is all anyone has to do.
/// `home` and `app` differ only in the checks.
enum Setup {
    static let id = "io.github.iamsuvrajeetdas.quietscape"
    private static let fm = FileManager.default

    private static func files(_ home: URL) -> (saver: URL, agent: URL, folder: URL) {
        (home.appendingPathComponent("Library/Screen Savers/Quietscape.saver"), home.appendingPathComponent("Library/LaunchAgents/\(id).plist"),
         home.appendingPathComponent("Library/Application Support/Quietscape"))
    }

    /// Copies out the screen saver that comes inside the app, and asks macOS to start the app at every login.
    static func run(home: URL = fm.homeDirectoryForCurrentUser, app: URL = Bundle.main.bundleURL) throws {
        let (saver, agent, _) = files(home), bundled = app.appendingPathComponent("Contents/PlugIns/Quietscape.saver")
        for f in [saver, agent] { try fm.createDirectory(at: f.deletingLastPathComponent(), withIntermediateDirectories: true) }
        if fm.fileExists(atPath: bundled.path), !fm.contentsEqual(atPath: bundled.path, andPath: saver.path) {
            if fm.fileExists(atPath: saver.path) { try fm.removeItem(at: saver) }
            try fm.copyItem(at: bundled, to: saver)
        }
        let old = NSDictionary(contentsOf: agent), spare = ["MallocSpaceEfficient": "1"] // macOS then keeps less spare memory, which saves about 5 MB
        if let path = (old?["ProgramArguments"] as? [String])?.first, fm.fileExists(atPath: path), old?["EnvironmentVariables"] as? [String: String] == spare { return }
        // SuccessfulExit false: start again after a crash, but stay closed after Quit.
        let job: [String: Any] = ["Label": id, "ProgramArguments": [app.appendingPathComponent("Contents/MacOS/Quietscape").path], "RunAtLoad": true,
                                  "KeepAlive": ["SuccessfulExit": false], "LimitLoadToSessionType": "Aqua", "EnvironmentVariables": spare, "AssociatedBundleIdentifiers": id]
        try PropertyListSerialization.data(fromPropertyList: job, format: .xml, options: 0).write(to: agent, options: .atomic)
    }

    /// Takes away everything outside the app itself, except a saved screen saver setting that `SaverSetting.restore` could not put back.
    /// Another app may use a folder with the same name, so only our own files go.
    static func remove(home: URL = fm.homeDirectoryForCurrentUser) {
        let (saver, agent, folder) = files(home)
        for f in [saver, agent, folder.appendingPathComponent("theme"), folder.appendingPathComponent("no-notch"), folder.appendingPathComponent("no-updates")] { try? fm.removeItem(at: f) }
        rmdir(folder.path) // does nothing when the folder still holds something
    }
}
