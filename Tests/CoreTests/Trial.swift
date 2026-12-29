import XCTest
import AppKit
import Core
@testable import PromptOffday

final class Trial: XCTestCase {
    @MainActor func testRoundTrip() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
        let executable = root.appendingPathComponent(".build/Trial.app/Contents/MacOS/Trial")
        try XCTSkipUnless(FileManager.default.isExecutableFile(atPath: executable.path), "Run Scripts/test.sh to build the test app")
        _ = NSApplication.shared
        func waitForUI(_ t: Double = 0.6) { RunLoop.main.run(until: Date().addingTimeInterval(t)) }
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
        waitForUI(1)
        let trial = try XCTUnwrap(NSRunningApplication(processIdentifier: task.processIdentifier))
        XCTAssertEqual(trial.bundleIdentifier, rule.key)
        m.prefs.days = Set(1...7)
        waitForUI()
        XCTAssertTrue(trial.isHidden)
        let previous = NSWorkspace.shared.frontmostApplication
        trial.activate(options: [.activateAllWindows])
        waitForUI()
        XCTAssertTrue(m.hud.panel?.isKeyWindow == true)
        m.hud.panel?.onEscape?()
        waitForUI()
        XCTAssertTrue(trial.isHidden)
        XCTAssertEqual(NSWorkspace.shared.frontmostApplication, previous)
        trial.activate()
        let shownBy = Date().addingTimeInterval(3)
        while m.hud.panel?.isKeyWindow != true && Date() < shownBy { waitForUI(0.05) }
        XCTAssertTrue(m.hud.panel?.isKeyWindow == true)
        m.hud.finish(.five)
        let activeBy = Date().addingTimeInterval(3)
        while !trial.isActive && Date() < activeBy { waitForUI(0.05) }
        XCTAssertTrue(trial.isActive)
        XCTAssertFalse(m.prefs.restricted(rule, at: Date()))
        m.prefs.allow(rule, for: nil)
        waitForUI()
        XCTAssertTrue(trial.isHidden)
        trial.activate()
        waitForUI(HUD.decisionTime + 1)
        XCTAssertNil(m.hud.panel)
        XCTAssertTrue(trial.isHidden)
        m.stop()
        waitForUI()
        XCTAssertFalse(trial.isHidden)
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
        wait()
        XCTAssertEqual(running().count, 1)
        m.prefs.days = Set(1...7)
        wait()
        m.tick()
        XCTAssertTrue(running().isEmpty)
        XCTAssertTrue(m.waiting.contains(rule.key))
        m.prefs.allow(rule, for: .five)
        wait(1.5)
        let reopened = try XCTUnwrap(running().first)
        XCTAssertNotEqual(reopened.processIdentifier, task.processIdentifier)
        m.prefs.allow(rule, for: nil)
        wait()
        m.tick()
        XCTAssertTrue(running().isEmpty)
        m.prefs.days = []
        wait(1.5)
        XCTAssertEqual(running().count, 1)
        XCTAssertTrue(m.waiting.isEmpty)
        for app in running() { app.terminate() }
        wait()
        let declines = Process()
        declines.executableURL = executable
        declines.arguments = ["--decline"]
        try declines.run()
        defer { m.stop(); if declines.isRunning { declines.terminate() } }
        wait()
        m.prefs.days = Set(1...7)
        wait()
        m.tick()
        XCTAssertTrue(declines.isRunning)
        XCTAssertTrue(m.waiting.isEmpty)
        m.prefs.days = []
        XCTAssertEqual(running().count, 1)
    }
}
