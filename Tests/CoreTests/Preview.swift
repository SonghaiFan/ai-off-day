import XCTest
import SwiftUI
@testable import PromptOffday

final class Preview: XCTestCase {
    @MainActor func testDashboard() throws {
        _ = NSApplication.shared
        let suite = UUID().uuidString
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        let model = Monitor(defaults: defaults)
        model.now = Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 29))!
        model.prefs.days = [3, 5, 7]
        model.running = ["app/com.anthropic.claudefordesktop", "cli/codex"]
        for dark in [false, true] {
            let view = NSHostingView(rootView: Dashboard(model: model).background(Color(nsColor: .windowBackgroundColor)))
            let window = NSWindow(contentRect: NSRect(origin: .zero, size: view.fittingSize),
                                  styleMask: .borderless, backing: .buffered, defer: false)
            window.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
            window.contentView = view
            view.layoutSubtreeIfNeeded()
            XCTAssertEqual(view.bounds.size, CGSize(width: 346, height: 438))
            let bitmap = try XCTUnwrap(view.bitmapImageRepForCachingDisplay(in: view.bounds))
            view.cacheDisplay(in: view.bounds, to: bitmap)
            if ProcessInfo.processInfo.environment["EXPORT_PREVIEWS"] == "1" {
                let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
                    .deletingLastPathComponent().deletingLastPathComponent()
                let file = dark ? "preview-dark.png" : "preview.png"
                try XCTUnwrap(bitmap.representation(using: .png, properties: [:]))
                    .write(to: root.appendingPathComponent("assets/" + file))
            }
        }
    }
}
