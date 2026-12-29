import AppKit

// A terminate request can be declined. Only observed exits create a relaunch obligation.
final class Restoration {
    private struct Entry: Codable {
        let url: URL
        let wasHidden: Bool
    }
    private struct Request {
        let app: NSRunningApplication
        let entry: Entry
        let sent = Date()
    }
    private let defaults: UserDefaults
    private let storageKey = "quitAndRestore.v1"
    private var requests = [String: Request]()
    private var reopening = Set<String>()
    private var failed = Set<String>()
    private var entries: [String: Entry] {
        didSet { defaults.set(try? JSONEncoder().encode(entries), forKey: storageKey) }
    }
    var waiting: Set<String> { Set(entries.keys) }
    var busy: Bool { !requests.isEmpty || !reopening.isEmpty }
    var onOpened: ((NSRunningApplication, Bool) -> Void)?
    init(defaults: UserDefaults) {
        self.defaults = defaults
        entries = defaults.data(forKey: storageKey).flatMap {
            try? JSONDecoder().decode([String: Entry].self, from: $0)
        } ?? [:]
    }

    func request(_ app: NSRunningApplication, wasHidden: Bool) -> Bool {
        guard let id = app.bundleIdentifier, let url = app.bundleURL,
              app != .current, !app.isTerminated, app.activationPolicy == .regular,
              id != "com.apple.finder", url.pathExtension == "app" else { return false }
        if requests[id] != nil { return true }
        guard app.terminate() else { return false }
        requests[id] = Request(app: app, entry: Entry(url: url, wasHidden: wasHidden))
        return true
    }

    func reconcile(keepClosed: Set<String>) {
        for (id, request) in requests {
            if request.app.isTerminated {
                entries[id] = request.entry
                requests[id] = nil
            } else if Date().timeIntervalSince(request.sent) > 15 {
                // A save dialog or cancellation belongs to the user. Never retry or force quit.
                requests[id] = nil
            }
        }
        for (id, entry) in entries where !reopening.contains(id) {
            if NSRunningApplication.runningApplications(withBundleIdentifier: id).contains(where: { !$0.isTerminated }) {
                entries[id] = nil
                failed.remove(id)
                continue
            }
            guard !keepClosed.contains(id), !failed.contains(id) else { continue }
            guard Bundle(url: entry.url)?.bundleIdentifier == id else { failed.insert(id); continue }
            reopening.insert(id)
            let config = NSWorkspace.OpenConfiguration()
            config.activates = false
            config.addsToRecentItems = false
            NSWorkspace.shared.openApplication(at: entry.url, configuration: config) { [weak self] app, _ in
                DispatchQueue.main.async {
                    guard let self else { return }
                    self.reopening.remove(id)
                    guard let app else { self.failed.insert(id); return }
                    self.entries[id] = nil
                    self.onOpened?(app, entry.wasHidden)
                }
            }
        }
    }
    func isRequesting(_ id: String) -> Bool { requests[id] != nil }
    func retry() { failed.removeAll() }
    var failures: Set<String> { failed }
}
