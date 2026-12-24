import AppKit
import CryptoKit

/// Keeps the app up to date. Once a day it asks GitHub for the newest version, and it installs that while the display is off.
/// It trusts only the signature: a package that was not signed with the private key is thrown away, wherever it came from.
final class Update {
    /// The public half of the key that signs every release. Share/Key.swift makes the pair. Empty: updates are off.
    static let key = "txkhW+vFBhO/PU8+8mRRZ5eoL5wmYj0MggmB3IvPr7w="
    static let releases = "https://github.com/iamsuvrajeetdas/quietscape/releases"
    static let day: TimeInterval = 24 * 3600
    static let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0"

    /// A newer version that could not be installed, for example because only an administrator may change the app.
    private(set) var blocked: String?
    private var ready: (app: URL, version: String)?
    private var last = Date.distantPast, busy = false, clock: Timer?

    func start() {
        guard !Update.key.isEmpty, clock == nil else { return }
        clock = .scheduledTimer(withTimeInterval: Update.day / 24, repeats: true) { [weak self] _ in self?.look() }
        clock?.tolerance = Update.day / 240
        DispatchQueue.main.asyncAfter(deadline: .now() + Update.day / 1440) { [weak self] in self?.look() } // not in the rush after login
    }

    func stop() {
        clock?.invalidate()
        clock = nil
        drop()
    }

    /// Called every hour and when the display wakes, because timers stand still while a Mac sleeps.
    func look() {
        guard clock != nil, !busy, Date().timeIntervalSince(last) > Update.day else { return }
        if ready != nil { return install(restart: true) } // the display was never off for a whole day
        last = Date()
        busy = true
        DispatchQueue.global(qos: .background).async {
            let newest = Update.newest(), found = newest.flatMap { Update.isNewer($0, than: Update.version) ? Update.fetch() : nil }
            DispatchQueue.main.async { [self] in
                busy = false
                if newest == nil { last = .distantPast } // no internet yet, so try again within the hour
                ready = found
                if clock == nil { drop() } // switched off in the meantime
            }
        }
    }

    /// Puts the new version in the place of this one. Without `restart` it is there the next time the app starts.
    func install(restart: Bool) {
        guard let new = ready else { return }
        // It may have waited for hours. Leave everything alone if someone moved, deleted or replaced the app, or if the waiting copy lost a file.
        let here = NSDictionary(contentsOf: Bundle.main.bundleURL.appendingPathComponent("Contents/Info.plist"))
        guard here?["CFBundleShortVersionString"] as? String == Update.version,
              Update.run("/usr/bin/codesign", ["--verify", "--deep", "--strict", new.app.path]) != nil else { return drop() }
        do { _ = try FileManager.default.replaceItemAt(Bundle.main.bundleURL, withItemAt: new.app, options: .usingNewMetadataOnly) } catch {
            blocked = new.version
            return drop()
        }
        drop()
        guard restart else { return }
        if ProcessInfo.processInfo.environment["XPC_SERVICE_NAME"] == Setup.id { exit(1) } // the login file starts the app again after a failure
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/bin/sh")
        p.arguments = ["-c", "while kill -0 $0 2>/dev/null; do sleep 0.2; done; open \"$1\"", "\(getpid())", Bundle.main.bundlePath]
        try? p.run()
        exit(0)
    }

    private func drop() {
        if let ready { try? FileManager.default.removeItem(at: ready.app.deletingLastPathComponent()) }
        ready = nil
    }

    static func isNewer(_ a: String, than b: String) -> Bool { a.compare(b, options: .numeric) == .orderedDescending }

    /// GitHub sends the address of the newest release on to one that ends in its version, such as v1.3.
    private static func newest() -> String? {
        guard let out = run("/usr/bin/curl", web + ["-IL", "-o", "/dev/null", "-w", "%{url_effective}", releases + "/latest"]),
              let name = String(decoding: out, as: UTF8.self).split(separator: "/").last, name.hasPrefix("v") else { return nil }
        return String(name.dropFirst())
    }

    private static func fetch() -> (app: URL, version: String)? {
        guard let folder = try? FileManager.default.url(for: .itemReplacementDirectory, in: .userDomainMask, appropriateFor: Bundle.main.bundleURL, create: true) else { return nil }
        let file = folder.appendingPathComponent("package")
        if run("/usr/bin/curl", web + ["-L", "--max-filesize", "50000000", "-o", file.path, releases + "/latest/download/Quietscape.update"]) != nil,
           let package = try? Data(contentsOf: file), let new = open(package, key: key, than: version, in: folder) { return new }
        try? FileManager.default.removeItem(at: folder)
        return nil
    }

    /// curl comes with macOS and leaves nothing in our memory. -q: ignore the user's own curl settings.
    private static let web = ["-q", "-sf", "--proto", "=https", "--max-time", "300"]

    /// A package is a signature of 64 bytes and then a zip file with the app. Nil unless it is ours, whole, newer and made for this macOS.
    static func open(_ package: Data, key: String, than current: String, in folder: URL) -> (app: URL, version: String)? {
        guard let raw = Data(base64Encoded: key), let lock = try? Curve25519.Signing.PublicKey(rawRepresentation: raw), package.count > 64 else { return nil }
        let zip = package.dropFirst(64), file = folder.appendingPathComponent("package"), app = folder.appendingPathComponent("Quietscape.app")
        guard lock.isValidSignature(package.prefix(64), for: zip), (try? zip.write(to: file)) != nil,
              run("/usr/bin/ditto", ["-xk", file.path, folder.path]) != nil,
              let info = NSDictionary(contentsOf: app.appendingPathComponent("Contents/Info.plist")),
              info["CFBundleIdentifier"] as? String == Setup.id, let version = info["CFBundleShortVersionString"] as? String, isNewer(version, than: current),
              let system = info["LSMinimumSystemVersion"] as? String else { return nil }
        let mac = ProcessInfo.processInfo.operatingSystemVersion
        return isNewer(system, than: "\(mac.majorVersion).\(mac.minorVersion)") ? nil : (app, version)
    }

    private static func run(_ tool: String, _ arguments: [String]) -> Data? {
        let p = Process(), out = Pipe()
        p.executableURL = URL(fileURLWithPath: tool)
        p.arguments = arguments
        p.standardOutput = out
        p.standardError = FileHandle.nullDevice
        guard (try? p.run()) != nil else { return nil }
        let data = out.fileHandleForReading.readDataToEndOfFile()
        p.waitUntilExit()
        return p.terminationStatus == 0 ? data : nil
    }
}
