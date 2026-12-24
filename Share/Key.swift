import CryptoKit
import Foundation
import Security

// The private key that signs releases. It lives in the login keychain of whoever publishes, and nowhere in this folder.
//   make             makes the key once and prints its public half for Base/Update.swift
//   sign <zip> <out> writes a package: the signature and then the zip
// No program is trusted to read the key, so macOS asks for the password each time a release is signed.

func stop(_ s: String) -> Never { FileHandle.standardError.write(Data((s + "\n").utf8)); exit(1) }
func why(_ s: OSStatus) -> String { SecCopyErrorMessageString(s, nil) as String? ?? "\(s)" }
let item: [CFString: Any] = [kSecClass: kSecClassGenericPassword, kSecAttrService: "Quietscape update key", kSecAttrAccount: "io.github.iamsuvrajeetdas.quietscape"]

let words = CommandLine.arguments.dropFirst()
switch (words.first, words.count) {
case ("make", 1):
    let key = Curve25519.Signing.PrivateKey()
    var access: SecAccess?
    guard SecAccessCreate("Quietscape update key" as CFString, [] as CFArray, &access) == errSecSuccess, let access else { stop("Could not protect the key.") }
    let new = item.merging([kSecAttrLabel: "Quietscape update key", kSecAttrAccess: access, kSecValueData: Data(key.rawRepresentation.base64EncodedString().utf8)]) { $1 }
    let done = SecItemAdd(new as CFDictionary, nil) // fails when there is a key already, so it can never be replaced by accident
    guard done == errSecSuccess else { stop("No key was made: \(why(done))") }
    print(key.publicKey.rawRepresentation.base64EncodedString())
case ("sign", 3):
    var found: CFTypeRef?
    let done = SecItemCopyMatching(item.merging([kSecReturnData: true]) { $1 } as CFDictionary, &found)
    guard done == errSecSuccess, let text = found as? Data, let raw = Data(base64Encoded: text), let key = try? Curve25519.Signing.PrivateKey(rawRepresentation: raw) else { stop("Could not read the key: \(why(done))") }
    let zip = try Data(contentsOf: URL(fileURLWithPath: words[2]))
    try (key.signature(for: zip) + zip).write(to: URL(fileURLWithPath: words[3]))
default: stop("Use: make, or sign <zip> <out>")
}
