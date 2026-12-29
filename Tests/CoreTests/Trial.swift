import XCTest
import AppKit
import Core
@testable import AIOffDay

final class Trial: XCTestCase {
    @MainActor private func eventually(timeout: TimeInterval = 6, file: StaticString = #filePath,
                                        line: UInt = #line, _ condition: () -> Bool) {
        let deadline = Date().addingTimeInterval(timeout)
        // AppKit can publish a transient state before the window animation ends.
        var stableSince: Date?
        while Date() < deadline {
            if condition() {
                if let since = stableSince, Date().timeIntervalSince(since) >= 0.4 { return }
                if stableSince == nil { stableSince = Date() }
            } else {
                stableSince = nil
            }
            RunLoop.main.run(until: Date().addingTimeInterval(0.05))
        }
        XCTFail("Window state did not settle", file: file, line: line)
    }

    @MainActor func testRoundTrip() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
        let executable = root.appendingPathComponent(".build/Trial.app/Contents/MacOS/Trial")
        try XCTSkipUnless(FileManager.default.isExecutableFile(atPath: executable.path), "Run Scripts/test.sh to build the test app")
        _ = NSApplication.shared
        let suite = UUID().uuidString
        let defaults = UserDefaults(suiteName: suite)!
        let m = Monitor(defaults: defaults)
        let rule = Rule(.app, "site.songhai.offday.trial", "Trial")
        m.prefs.ignored = Set(Rule.defaults.map(\.id))
        m.prefs.custom = [rule]
        m.start()
        let task = Process()
        task.executableURL = executable
        try task.run()
        defer { m.stop(); if task.isRunning { task.terminate() }; defaults.removePersistentDomain(forName: suite) }
        eventually { NSRunningApplication(processIdentifier: task.processIdentifier)?.isFinishedLaunching == true }
        let trial = try XCTUnwrap(NSRunningApplication(processIdentifier: task.processIdentifier))
        XCTAssertEqual(trial.bundleIdentifier, rule.key)
        m.prefs.days = Set(1...7)
        eventually { trial.isHidden && !trial.isActive && NSWorkspace.shared.frontmostApplication != nil }
        let previous = try XCTUnwrap(NSWorkspace.shared.frontmostApplication)
        trial.activate(options: [.activateAllWindows])
        eventually { m.hud.panel?.isKeyWindow == true && trial.isActive && !trial.isHidden }
        m.hud.panel?.onEscape?()
        eventually { trial.isHidden && !trial.isActive }
        eventually { NSWorkspace.shared.frontmostApplication == previous }
        trial.activate()
        eventually { m.hud.panel?.isKeyWindow == true && trial.isActive && !trial.isHidden }
        m.hud.finish(.five)
        eventually { trial.isActive && !trial.isHidden }
        XCTAssertFalse(m.prefs.restricted(rule, at: Date()))
        m.prefs.allow(rule, for: nil)
        eventually { trial.isHidden && !trial.isActive }
        trial.activate()
        eventually { m.hud.panel?.isKeyWindow == true && trial.isActive && !trial.isHidden }
        eventually(timeout: HUD.decisionTime + 4) { m.hud.panel == nil && trial.isHidden }
        XCTAssertNil(m.hud.panel)
        XCTAssertTrue(trial.isHidden)
        m.stop()
        eventually { !trial.isHidden }
    }
}

extension Trial {
    @MainActor func testQuitAndRestore() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
        let executable = root.appendingPathComponent(".build/Trial.app/Contents/MacOS/Trial")
        try XCTSkipUnless(FileManager.default.isExecutableFile(atPath: executable.path))
        _ = NSApplication.shared
        func wait(_ seconds: Double = 1) { RunLoop.main.run(until: Date().addingTimeInterval(seconds)) }
        let suite = UUID().uuidString
        let defaults = UserDefaults(suiteName: suite)!
        let m = Monitor(defaults: defaults)
        let rule = Rule(.app, "site.songhai.offday.trial", "Trial")
        func running() -> [NSRunningApplication] {
            NSRunningApplication.runningApplications(withBundleIdentifier: rule.key).filter { !$0.isTerminated }
        }
        m.prefs.ignored = Set(Rule.defaults.map(\.id))
        m.prefs.custom = [rule]
        m.prefs.setQuit(true, for: rule)
        m.start()
        defer {
            m.stop()
            for app in running() { app.terminate() }
            defaults.removePersistentDomain(forName: suite)
        }
        m.prefs.days = Set(1...7)
        m.prefs.days = []
        wait(0.4)
        XCTAssertTrue(running().isEmpty)
        let task = Process()
        task.executableURL = executable
        try task.run()
        eventually { running().count == 1 && running().first?.isFinishedLaunching == true }
        m.prefs.days = Set(1...7)
        eventually { running().isEmpty }
        m.tick()
        XCTAssertTrue(running().isEmpty)
        XCTAssertTrue(m.waiting.contains(rule.key))
        m.prefs.allow(rule, for: .five)
        eventually { running().first?.isFinishedLaunching == true && m.waiting.isEmpty }
        let reopened = try XCTUnwrap(running().first)
        XCTAssertNotEqual(reopened.processIdentifier, task.processIdentifier)
        m.prefs.allow(rule, for: nil)
        eventually { running().isEmpty }
        m.tick()
        XCTAssertTrue(running().isEmpty)
        m.prefs.days = []
        eventually { running().first?.isFinishedLaunching == true && m.waiting.isEmpty }
        XCTAssertEqual(running().count, 1)
        XCTAssertTrue(m.waiting.isEmpty)
        for app in running() { app.terminate() }
        eventually { running().isEmpty }
        let declines = Process()
        declines.executableURL = executable
        declines.arguments = ["--decline"]
        try declines.run()
        defer { m.stop(); if declines.isRunning { declines.terminate() } }
        eventually { running().first?.isFinishedLaunching == true }
        m.prefs.days = Set(1...7)
        wait()
        m.tick()
        XCTAssertTrue(declines.isRunning)
        XCTAssertTrue(m.waiting.isEmpty)
        m.prefs.days = []
        XCTAssertEqual(running().count, 1)
    }
}
