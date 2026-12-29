import XCTest
import SwiftUI
@testable import AIOffDay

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
            XCTAssertEqual(view.bounds.size, CGSize(width: 356, height: 476))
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

extension Preview {
    @MainActor func testBrand() throws {
        _ = NSApplication.shared
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
        let exporting = ProcessInfo.processInfo.environment["EXPORT_PREVIEWS"] == "1"
        XCTAssertFalse(RoadSign.artwork.isTemplate)
        for state in RoadSign.State.allCases {
            let icon = RoadSign.template(state)
            XCTAssertTrue(icon.isTemplate)
            XCTAssertEqual(icon.size, NSSize(width: 20, height: 18))
            XCTAssertNotNil(icon.tiffRepresentation)
        }
        let reminder = FullScreenReminder(name: "Claude", interactive: true, quits: false,
                                          duration: HUD.decisionTime) { _ in }
        for size in [CGSize(width: 1120, height: 650), CGSize(width: 540, height: 440)] {
            let view = NSHostingView(rootView: reminder.frame(width: size.width, height: size.height)
                .background(Color.black))
            let window = NSWindow(contentRect: NSRect(origin: .zero, size: size),
                                  styleMask: .borderless, backing: .buffered, defer: false)
            window.contentView = view
            view.layoutSubtreeIfNeeded()
            XCTAssertEqual(view.bounds.size, size)
            if exporting {
                try FileManager.default.createDirectory(at: root.appendingPathComponent("dist/brand"), withIntermediateDirectories: true)
                let image = try XCTUnwrap(view.bitmapImageRepForCachingDisplay(in: view.bounds))
                view.cacheDisplay(in: view.bounds, to: image)
                let path = size.width > 600 ? "assets/reminder.png" : "dist/brand/narrow.png"
                try XCTUnwrap(image.representation(using: .png, properties: [:])).write(to: root.appendingPathComponent(path))
            }
        }
    }
}
