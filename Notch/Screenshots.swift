import AppKit
import UniformTypeIdentifiers

/// Finds the screenshots that macOS saved. It reads the folder itself, because Spotlight only knows a new file after a while.
enum Screenshots {
    /// The place chosen in the screenshot options. macOS 27 has a name of its own for it.
    static var chosen: URL? {
        let set = UserDefaults(suiteName: "com.apple.screencapture")
        return (set?.string(forKey: "location-screenshot") ?? set?.string(forKey: "location")).map { URL(fileURLWithPath: ($0 as NSString).expandingTildeInPath) }
    }
    /// The Desktop, unless another place was chosen.
    static var folder: URL { chosen ?? FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Desktop") }

    /// For the others macOS asks the user first, and that question must not come out of nowhere.
    static func isOpenToAll(_ folder: URL) -> Bool {
        let home = plain(FileManager.default.homeDirectoryForCurrentUser).path, here = plain(folder).path + "/"
        return here.hasPrefix(home + "/") && !["Desktop", "Documents", "Downloads", "Library"].contains { here.hasPrefix("\(home)/\($0)/") }
    }

    /// Does it hold other pictures too, such as family photos? Then only the screenshots in it count.
    static func isMixed(_ folder: URL) -> Bool {
        let home = FileManager.default.homeDirectoryForCurrentUser
        return [home, home.appendingPathComponent("Pictures")].contains { plain($0).path == plain(folder).path }
    }

    /// Saves a picture there under a free name.
    static func save(_ f: URL, in folder: URL) -> Bool {
        let name = f.deletingPathExtension().lastPathComponent
        for i in 1...99 {
            let to = folder.appendingPathComponent(i == 1 ? name : "\(name) \(i)").appendingPathExtension(f.pathExtension)
            do { try FileManager.default.copyItem(at: f, to: to); return true } catch CocoaError.fileWriteFileExists { continue } catch { return false }
        }
        return false
    }

    /// `all` also takes pictures that someone put there, by the time they came in. A folder of its own holds nothing else. On a Desktop only the screenshots count.
    /// Throws when macOS does not let the app into the folder.
    static func newest(_ n: Int, in folder: URL, all: Bool = false) throws -> [Shelf.Item] {
        let files = try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: [.creationDateKey, .addedToDirectoryDateKey], options: .skipsHiddenFiles)
            .filter { isPicture($0) }
            .map { f in
                let v = try? f.resourceValues(forKeys: [.creationDateKey, .addedToDirectoryDateKey])
                return (file: f, date: (all ? v?.addedToDirectoryDate : nil) ?? v?.creationDate ?? .distantPast)
            }
            .sorted { $0.date > $1.date }
        var found: [Shelf.Item] = []
        // Look at each file once. A lazy filter looks twice, and crashes when a file disappears in between.
        for f in files where found.count < n && (all || getxattr(f.file.path, "com.apple.metadata:kMDItemIsScreenCapture", nil, 0, 0, 0) >= 0) { // macOS marks every screenshot it saves
            found.append(Shelf.Item(content: .file(plain(f.file)), date: f.date))
        }
        return found
    }

    /// One spelling per file, so a screenshot that is copied in Finder is not on the board twice.
    static func plain(_ f: URL) -> URL { ((f as NSURL).filePathURL ?? f).resolvingSymlinksInPath() }

    /// Some apps copy a picture as a file that they delete soon after.
    static func isPassing(_ f: URL) -> Bool { f.path.hasPrefix(plain(FileManager.default.temporaryDirectory).path) || f.path.contains("/Caches/") }

    /// When the file was last changed. Nil for a copy, which never changes.
    static func changed(_ c: Shelf.Content) -> Date? {
        guard case .file(let f) = c else { return nil }
        return (try? FileManager.default.attributesOfItem(atPath: f.path))?[.modificationDate] as? Date
    }

    static func isPicture(_ f: URL) -> Bool { UTType(filenameExtension: f.pathExtension)?.conforms(to: .image) ?? false }
}
