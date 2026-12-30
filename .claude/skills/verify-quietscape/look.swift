#!/usr/bin/env swift
// Reads the running Quietscape and changes nothing.
//   look.swift doctor          is the installed app worth testing?
//   look.swift windows         its windows: number, layer, place and size
//   look.swift power [seconds] processor, energy and memory, 20 seconds by default
import AppKit

let id = "io.github.iamsuvrajeetdas.quietscape", args = Array(CommandLine.arguments.dropFirst())
let app = NSRunningApplication.runningApplications(withBundleIdentifier: id).first
let data = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support/Quietscape")
func has(_ name: String) -> Bool { FileManager.default.fileExists(atPath: data.appendingPathComponent(name).path) }
func stop(_ why: String) -> Never { print("FAILED: \(why)"); exit(1) }

switch args.first {
case "doctor":
    guard let app, let place = app.bundleURL else { stop("Quietscape is not running. Start it with: open -b \(id)") }
    let sign = Process()
    sign.executableURL = URL(fileURLWithPath: "/usr/bin/codesign")
    sign.arguments = ["--verify", "--deep", "--strict", place.path]
    try sign.run(); sign.waitUntilExit()
    let shots = UserDefaults(suiteName: "com.apple.screencapture"), folder = shots?.string(forKey: "location-screenshot") ?? shots?.string(forKey: "location")
    print("app:         \(place.path), process \(app.processIdentifier)")
    print("version:     \(Bundle(url: place)?.infoDictionary?["CFBundleShortVersionString"] ?? "unknown")")
    print("wallpaper:   \((try? String(contentsOf: data.appendingPathComponent("theme"), encoding: .utf8)) ?? "none picked yet")")
    print("notch board: \(has("no-notch") ? "off" : "on"), automatic updates: \(has("no-updates") ? "off" : "on")")
    print("notch here:  \(NSScreen.screens.contains { $0.safeAreaInsets.top > 0 } ? "yes" : "no, so there is no board")")
    print("screenshots: \(folder ?? "~/Desktop (nothing chosen)")")
    let low = ProcessInfo.processInfo.isLowPowerModeEnabled, calm = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
    print("motion:      \(low ? "paused by Low Power Mode" : calm ? "paused by Reduce Motion" : "allowed")")
    if sign.terminationStatus != 0 { stop("the signature of the app is broken") }
    print("ok: worth testing")
case "windows":
    guard let app else { stop("Quietscape is not running") }
    let all = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] ?? []
    for w in all where w[kCGWindowOwnerPID as String] as? pid_t == app.processIdentifier {
        let b = w[kCGWindowBounds as String] as? [String: Double] ?? [:]
        print("\(w[kCGWindowNumber as String] ?? 0) layer \(w[kCGWindowLayer as String] ?? 0) at \(Int(b["X"] ?? 0)),\(Int(b["Y"] ?? 0)) size \(Int(b["Width"] ?? 0))x\(Int(b["Height"] ?? 0))")
    }
case "power":
    guard let app else { stop("Quietscape is not running") }
    func usage() -> rusage_info_v6 {
        var i = rusage_info_v6()
        let r = withUnsafeMutablePointer(to: &i) { $0.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) { proc_pid_rusage(app.processIdentifier, RUSAGE_INFO_V6, $0) } }
        if r != 0 { stop("macOS gave no numbers") }
        return i
    }
    var clock = mach_timebase_info()
    mach_timebase_info(&clock)
    let a = usage(), start = Date()
    Thread.sleep(forTimeInterval: args.count > 1 ? Double(args[1]) ?? 20 : 20)
    let b = usage(), s = Date().timeIntervalSince(start)
    let busy = Double(b.ri_user_time + b.ri_system_time - a.ri_user_time - a.ri_system_time) * Double(clock.numer) / Double(clock.denom) / 1e9
    print(String(format: "%.2f%% of one core, %.2f mW, %.1f million instructions a second, %.0f MB", busy / s * 100, Double(b.ri_energy_nj - a.ri_energy_nj) / 1e6 / s,
                 Double(b.ri_instructions - a.ri_instructions) / 1e6 / s, Double(b.ri_phys_footprint) / 1048576))
default: stop("use doctor, windows or power")
}
