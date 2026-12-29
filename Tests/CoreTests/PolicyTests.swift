import XCTest
import Core
import SwiftUI
@testable import PromptOffday

final class PolicyTests: XCTestCase {
    func testGate() throws {
        let now = Date()
        let rule = Rule.defaults[0]
        var gate = Gate()
        var prefs = Preferences()
        XCTAssertFalse(gate.remind(rule, prefs, now: now))
        prefs.days = Set(1...7)
        prefs.ignored.insert(rule.id)
        XCTAssertFalse(gate.remind(rule, prefs, now: now))
        prefs.ignored.removeAll()
        prefs.pausedUntil = now.addingTimeInterval(10)
        XCTAssertFalse(gate.remind(rule, prefs, now: now))
        XCTAssertTrue(gate.remind(rule, prefs, now: now.addingTimeInterval(10)))
        XCTAssertFalse(gate.remind(rule, prefs, now: now.addingTimeInterval(1809)))
        XCTAssertTrue(gate.remind(rule, prefs, now: now.addingTimeInterval(1810)))
        let saved = try JSONDecoder().decode(Preferences.self, from: JSONEncoder().encode(prefs))
        XCTAssertEqual(saved.days, prefs.days)
        XCTAssertEqual(saved.pausedUntil, prefs.pausedUntil)
    }
    func testLaunches() {
        var gate = Gate()
        XCTAssertEqual(gate.launches(["1":"claude"]), [])
        XCTAssertEqual(gate.launches(["1":"claude","2":"codex"]), ["codex"])
        XCTAssertEqual(gate.launches(["2":"codex"]), [])
        XCTAssertEqual(gate.launches(["3":"codex"]), ["codex"])
    }
    func testLocalMidnight() {
        var prefs = Preferences()
        prefs.days = [3]
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Australia/Melbourne")!
        let start = calendar.date(from: DateComponents(year: 2026, month: 12, day: 29))!
        XCTAssertFalse(prefs.scheduled(start.addingTimeInterval(-1), calendar: calendar))
        XCTAssertTrue(prefs.scheduled(start, calendar: calendar))
        XCTAssertFalse(prefs.scheduled(calendar.date(byAdding: .day, value: 1, to: start)!, calendar: calendar))
    }
    func testTerminal() throws {
        var gate = Gate()
        _ = gate.launches(try XCTUnwrap(Terminal.snapshot()))
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/script")
        task.arguments = ["-q", "/dev/null", "/bin/sleep", "2"]
        let pipe = Pipe()
        task.standardInput = pipe
        try task.run()
        defer { task.waitUntilExit() }
        Thread.sleep(forTimeInterval: 0.3)
        XCTAssertTrue(gate.launches(try XCTUnwrap(Terminal.snapshot())).contains("sleep"))
    }
    @MainActor func testHUD() throws {
        let app = NSApplication.shared
        let front = NSWorkspace.shared.frontmostApplication?.processIdentifier
        let hud = HUD()
        let screen = try XCTUnwrap(NSScreen.screens.first { $0.frame.contains(NSEvent.mouseLocation) } ?? NSScreen.main)
        hud.show("全屏提醒测试")
        let panel = try XCTUnwrap(app.windows.compactMap { $0 as? NSPanel }.first { $0.isVisible && $0.ignoresMouseEvents })
        XCTAssertEqual(panel.frame, screen.frame)
        XCTAssertEqual(panel.contentView?.bounds.size, screen.frame.size)
        XCTAssertTrue(panel.collectionBehavior.contains(.fullScreenAuxiliary))
        XCTAssertFalse(panel.isKeyWindow)
        XCTAssertEqual(front, NSWorkspace.shared.frontmostApplication?.processIdentifier)
        RunLoop.current.run(until: Date().addingTimeInterval(3.3))
        XCTAssertFalse(panel.isVisible)
    }
}
