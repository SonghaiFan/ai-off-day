import SwiftUI
import Core

final class ReminderPanel: NSPanel {
    override var canBecomeKey: Bool { !ignoresMouseEvents }
    var onEscape: (() -> Void)?
    override func sendEvent(_ event: NSEvent) {
        if event.type == .keyDown && event.keyCode == 53 { onEscape?(); return }
        super.sendEvent(event)
    }
}

final class HUD {
    static let duration: TimeInterval = 3
    static let decisionTime: TimeInterval = 8
    private(set) var panel: ReminderPanel?
    private var dismiss: Timer?
    private var completion: ((Allowance?) -> Void)?

    func close() {
        dismiss?.invalidate()
        completion = nil
        panel?.orderOut(nil)
        panel = nil
    }
    func finish(_ selection: Allowance?) {
        let action = completion
        close()
        action?(selection)
    }
    func show(_ name: String, interactive: Bool = false, quits: Bool = false, action: ((Allowance?) -> Void)? = nil) {
        close()
        let screen = NSScreen.screens.first { $0.frame.contains(NSEvent.mouseLocation) } ?? NSScreen.main
        guard let frame = screen?.frame else { action?(nil); return }
        completion = action
        let window = ReminderPanel(contentRect: frame, styleMask: [.borderless, .nonactivatingPanel],
                                   backing: .buffered, defer: false)
        panel = window
        window.backgroundColor = .clear
        window.isOpaque = false
        window.hasShadow = false
        window.hidesOnDeactivate = false
        window.ignoresMouseEvents = !interactive
        window.level = .screenSaver
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        window.onEscape = { [weak self] in self?.finish(nil) }
        let seconds = interactive ? Self.decisionTime : Self.duration
        window.contentView = NSHostingView(rootView: FullScreenReminder(name: name, interactive: interactive,
            quits: quits, duration: seconds) { [weak self, weak window] selection in
                guard self?.panel === window else { return }
                self?.finish(selection)
            })
        window.setFrame(frame, display: true)
        window.orderFrontRegardless()
        if interactive { window.makeKey() }
        let timer = Timer(timeInterval: seconds, repeats: false) { [weak self] _ in self?.finish(nil) }
        dismiss = timer
        RunLoop.main.add(timer, forMode: .common)
    }
}
