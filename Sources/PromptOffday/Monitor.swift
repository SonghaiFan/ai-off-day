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
                defaults.set(data, forKey: "schedule")
            }
            if started { reconcile() }
            update?()
        }
    }
    @Published var now = Date()
    @Published var running = Set<String>()
    @Published var available = true
    private let defaults: UserDefaults
    private var gate = Gate()
    var update: (() -> Void)?
    let hud = HUD()
    private var timer: Timer?
    private var started = false
    private var restricted = Set<String>()
    private var hidden = [pid_t: NSRunningApplication]()
    private var previous: NSRunningApplication?
    private var pending: NSRunningApplication?
    var paused: Bool { prefs.pausedUntil > now }
    var active: Bool { prefs.scheduled(now) && !paused }
    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        prefs = defaults.data(forKey: "schedule").flatMap {
            try? JSONDecoder().decode(Preferences.self, from: $0)
        } ?? Preferences()
    }
    func start() {
        started = true
        let center = NSWorkspace.shared.notificationCenter
        center.addObserver(self, selector: #selector(focus), name: NSWorkspace.didActivateApplicationNotification, object: nil)
        center.addObserver(self, selector: #selector(resume), name: NSWorkspace.didWakeNotification, object: nil)
        tick()
        if let app = NSWorkspace.shared.frontmostApplication, eligible(app) { previous = app }
        timer = Timer.scheduledTimer(withTimeInterval: 3, repeats: true) { [weak self] _ in self?.tick() }
        timer?.tolerance = 0.5
    }
    func stop() {
        started = false
        timer?.invalidate()
        NSWorkspace.shared.notificationCenter.removeObserver(self)
        hud.close()
        pending = nil
        restricted.removeAll()
        restore()
    }
    @objc private func resume() {
        _ = gate.launches(Terminal.snapshot() ?? [:])
        tick()
    }
    private func eligible(_ app: NSRunningApplication) -> Bool {
        app.activationPolicy == .regular && !app.isTerminated && !app.isHidden
            && !restricted.contains(app.bundleIdentifier ?? "") && app != .current
    }
    private func hide(_ app: NSRunningApplication) {
        guard app != .current, !app.isTerminated, !app.isHidden else { return }
        // AppKit may report false even when the hide takes effect asynchronously.
        hidden[app.processIdentifier] = app
        app.hide()
    }
    private func restore() {
        for (pid, app) in hidden {
            if app.isTerminated || !restricted.contains(app.bundleIdentifier ?? "") {
                hidden.removeValue(forKey: pid)
                if !app.isTerminated && app.isHidden { app.unhide() }
            }
        }
    }
    // Reconcile transitions only. A periodic scan must never bury an open decision.
    private func reconcile() {
        now = Date()
        let old = restricted
        restricted = Set(prefs.rules.filter { $0.kind == .app && prefs.restricted($0, at: now) }.map(\.key))
        if let app = pending, app.isTerminated || !restricted.contains(app.bundleIdentifier ?? "") {
            pending = nil
            hud.close()
        }
        restore()
        let added = restricted.subtracting(old)
        if !added.isEmpty {
            for app in NSWorkspace.shared.runningApplications where added.contains(app.bundleIdentifier ?? "") {
                hide(app)
            }
        }
    }
    @objc private func focus(_ note: Notification) {
        guard let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
              app != .current, app.isActive else { return }
        if let target = pending {
            if target == app { return }
            pending = nil
            hud.close()
            hide(target)
        }
        guard let rule = prefs.rules.first(where: { $0.kind == .app && $0.key == app.bundleIdentifier }),
              prefs.restricted(rule, at: Date()) else {
            if eligible(app) { previous = app }
            return
        }
        pending = app
        hud.show(rule.title, interactive: true) { [weak self] duration in
            guard let self, self.pending == app else { return }
            self.pending = nil
            guard self.prefs.restricted(rule, at: Date()) else { return }
            if let duration {
                self.prefs.allow(rule, for: duration)
            } else {
                let wasActive = app.isActive
                self.hide(app)
                if wasActive, let last = self.previous, self.eligible(last) { last.activate() }
            }
        }
    }
    func tick() {
        reconcile()
        let apps = Set(NSWorkspace.shared.runningApplications.compactMap(\.bundleIdentifier))
        let snapshot = Terminal.snapshot()
        available = snapshot != nil
        let new = snapshot.map { gate.launches($0) } ?? []
        let names = Set(snapshot?.values.map { $0 } ?? [])
        running = Set(prefs.rules.filter { $0.kind == .app ? apps.contains($0.key) : names.contains($0.key) }.map(\.id))
        if pending == nil {
            for rule in prefs.rules where rule.kind == .cli && new.contains(rule.key) {
                if gate.remind(rule, prefs) { hud.show(rule.title); break }
            }
        }
        update?()
    }
}
