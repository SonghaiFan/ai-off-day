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
        waitForUI()
        m.hud.finish(.five)
        waitForUI()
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
