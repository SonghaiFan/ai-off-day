import AppKit
import SwiftUI
import Core

enum Terminal {
    static func snapshot() -> [String: String]? {
        var mib = [CTL_KERN, KERN_PROC, KERN_PROC_UID, Int32(getuid())]
        var size = 0
        guard sysctl(&mib, 4, nil, &size, nil, 0) == 0 else { return nil }
        let stride = MemoryLayout<kinfo_proc>.stride
        var rows = Array(repeating: kinfo_proc(), count: size / stride + 32)
        size = rows.count * stride
        let result = rows.withUnsafeMutableBytes { sysctl(&mib, 4, $0.baseAddress, &size, nil, 0) }
        guard result == 0 else { return nil }
        var names = [String: String]()
        for row in rows.prefix(size / stride) where row.kp_eproc.e_tdev != -1 {
            let p = row.kp_proc
            var buffer = [CChar](repeating: 0, count: 256)
            guard proc_name(p.p_pid, &buffer, UInt32(buffer.count)) > 0 else { continue }
            let name = String(cString: buffer)
            names["\(p.p_pid)-\(p.p_starttime.tv_sec)-\(name)"] = name
        }
        return names
    }
}

final class Monitor: ObservableObject {
    @Published var prefs: Preferences {
        didSet {
            if let data = try? JSONEncoder().encode(prefs) {
                UserDefaults.standard.set(data, forKey: "schedule")
            }
            update?()
        }
    }
    @Published var now = Date()
    @Published var running = Set<String>()
    @Published var available = true
    var gate = Gate()
    var update: (() -> Void)?
    let hud = HUD()
    private var timer: Timer?
    var paused: Bool { prefs.pausedUntil > now }
    var active: Bool { prefs.scheduled(now) && !paused }
    init() {
        prefs = UserDefaults.standard.data(forKey: "schedule").flatMap {
            try? JSONDecoder().decode(Preferences.self, from: $0)
        } ?? Preferences()
    }
    func start() {
        let center = NSWorkspace.shared.notificationCenter
        center.addObserver(self, selector: #selector(focus), name: NSWorkspace.didActivateApplicationNotification, object: nil)
        center.addObserver(self, selector: #selector(resume), name: NSWorkspace.didWakeNotification, object: nil)
        tick()
        timer = Timer.scheduledTimer(withTimeInterval: 3, repeats: true) { [weak self] _ in self?.tick() }
        timer?.tolerance = 0.5
    }
    @objc private func resume() {
        _ = gate.launches(Terminal.snapshot() ?? [:])
        tick()
    }
    @objc private func focus(_ note: Notification) {
        guard let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
              let rule = prefs.rules.first(where: { $0.kind == .app && $0.key == app.bundleIdentifier }) else { return }
        notify(rule)
    }
    private func notify(_ rule: Rule) {
        if gate.remind(rule, prefs) { hud.show(rule.title) }
    }
    func tick() {
        now = Date()
        let apps = Set(NSWorkspace.shared.runningApplications.compactMap(\.bundleIdentifier))
        let snapshot = Terminal.snapshot()
        available = snapshot != nil
        let new = snapshot.map { gate.launches($0) } ?? []
        let names = Set(snapshot?.values.map { $0 } ?? [])
        running = Set(prefs.rules.filter { $0.kind == .app ? apps.contains($0.key) : names.contains($0.key) }.map(\.id))
        for rule in prefs.rules where rule.kind == .cli && new.contains(rule.key) { notify(rule) }
        update?()
    }
}

final class HUD {
    static let duration: TimeInterval = 3
    private var panel: NSPanel?
    private var dismiss: Timer?
    func show(_ name: String) {
        dismiss?.invalidate()
        panel?.orderOut(nil)
        let screen = NSScreen.screens.first { $0.frame.contains(NSEvent.mouseLocation) } ?? NSScreen.main
        guard let frame = screen?.frame else { return }
        let view = NSHostingView(rootView: FullScreenReminder(name: name))
        let window = NSPanel(contentRect: frame,
                             styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        window.backgroundColor = .clear
        window.isOpaque = false
        window.hasShadow = false
        window.hidesOnDeactivate = false
        window.ignoresMouseEvents = true
        window.level = .screenSaver
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        window.contentView = view
        window.setFrame(frame, display: true)
        window.orderFrontRegardless()
        panel = window
        let timer = Timer(timeInterval: Self.duration, repeats: false) { [weak self, weak window] _ in
            window?.orderOut(nil)
            if self?.panel === window { self?.panel = nil }
        }
        dismiss = timer
        RunLoop.main.add(timer, forMode: .common)
    }
}
