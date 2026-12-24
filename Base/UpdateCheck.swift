import CryptoKit
import Foundation

/// Tests that only a whole, newer package with our signature is accepted.
func checkUpdate() {
    let fm = FileManager.default, mine = Curve25519.Signing.PrivateKey(), key = mine.publicKey.rawRepresentation.base64EncodedString()
    let dir = fm.temporaryDirectory.appendingPathComponent("quietscape-update-\(getpid())")
    defer { try? fm.removeItem(at: dir) }
    func need(_ ok: Bool, _ what: String) { if !ok { print("FAILED: update: \(what)"); try? fm.removeItem(at: dir); exit(1) } }
    func zip(_ version: String, id: String = Setup.id, system: String = "13.0") -> Data {
        let app = dir.appendingPathComponent("make/Quietscape.app"), file = dir.appendingPathComponent("made.zip")
        try! fm.createDirectory(at: app.appendingPathComponent("Contents"), withIntermediateDirectories: true)
        ["CFBundleIdentifier": id, "CFBundleShortVersionString": version, "LSMinimumSystemVersion": system].map { ($0, $1) }
            .reduce(into: NSMutableDictionary()) { $0[$1.0] = $1.1 }.write(to: app.appendingPathComponent("Contents/Info.plist"), atomically: true)
        try? fm.removeItem(at: file)
        let p = try! Process.run(URL(fileURLWithPath: "/usr/bin/ditto"), arguments: ["-c", "-k", "--keepParent", app.path, file.path])
        p.waitUntilExit()
        return try! Data(contentsOf: file)
    }
    func signed(_ zip: Data, _ by: Curve25519.Signing.PrivateKey) -> Data { try! by.signature(for: zip) + zip }
    var turn = 0
    func opens(_ package: Data, key k: String? = nil, than current: String = "1.9") -> String? {
        turn += 1
        let folder = dir.appendingPathComponent("open\(turn)")
        try! fm.createDirectory(at: folder, withIntermediateDirectories: true)
        let new = Update.open(package, key: k ?? key, than: current, in: folder)
        if new == nil, package.count < 65 || k != nil { need(!fm.fileExists(atPath: folder.appendingPathComponent("Quietscape.app").path), "unpacked something it does not trust") }
        return new?.version
    }
    let good = signed(zip("1.10"), mine)
    need(opens(good) == "1.10", "refused a good package")
    need(opens(good, key: Curve25519.Signing.PrivateKey().publicKey.rawRepresentation.base64EncodedString()) == nil, "accepted a package signed by someone else")
    need(opens(good, key: "") == nil, "accepted a package without a key")
    for at in [0, 63, 64, good.count / 2, good.count - 1] { var bad = good; bad[at] ^= 1; need(opens(bad) == nil, "accepted a damaged package") }
    for size in [0, 10, 64, 65, good.count - 1] { need(opens(good.prefix(size)) == nil, "accepted a part of a package") }
    need(opens(good, than: "1.10") == nil && opens(good, than: "2.0") == nil, "accepted a version that is not newer")
    need(opens(signed(zip("3.0", id: "some.other.app"), mine)) == nil, "accepted another app")
    need(opens(signed(zip("3.0", system: "99.0"), mine)) == nil, "accepted a version this macOS cannot run")
    print("ok: updates, \(turn) packages")
}
