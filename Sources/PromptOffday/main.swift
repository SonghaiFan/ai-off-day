import SwiftUI
import Core

final class AppDelegate: NSObject, NSApplicationDelegate {
    let model = Monitor()
    let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    let popover = NSPopover()

    func applicationDidFinishLaunching(_ notification: Notification) {
        let controller = NSHostingController(rootView: Dashboard(model: model))
        popover.contentViewController = controller
        popover.behavior = .transient
        item.button?.target = self
        item.button?.action = #selector(toggle)
        model.update = { [weak self] in self?.refresh() }
        model.start()
        if UserDefaults.standard.data(forKey: "schedule") == nil || CommandLine.arguments.contains("--show") { toggle() }
    }
    func applicationWillTerminate(_ notification: Notification) { model.stop() }
    func refresh() {
        let name = model.paused ? "pause.circle" : model.active ? "circle.lefthalf.filled" : "circle"
        let title = "AI off day · " + (model.paused ? "已暂停" : model.active ? "停问日" : "自由使用")
        if item.button?.toolTip == title { return }
        item.button?.image = NSImage(systemSymbolName: name, accessibilityDescription: "AI off day")
        item.button?.toolTip = title
    }
    @objc func toggle() {
        guard let button = item.button else { return }
        if popover.isShown { popover.performClose(nil); return }
        NSApp.activate(ignoringOtherApps: true)
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
    }
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !popover.isShown { toggle() }
        return true
    }
}
let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let delegate = AppDelegate()
app.delegate = delegate
app.run()
