import Foundation

public struct Rule: Codable, Identifiable, Equatable {
    public enum Kind: String, Codable { case app, cli }
    public let kind: Kind
    public let key: String
    public let title: String
    public var id: String { kind.rawValue + "/" + key }
    public init(_ kind: Kind, _ key: String, _ title: String) {
        self.kind = kind
        self.key = key
        self.title = title
    }
    public static let defaults: [Rule] = [
        Rule(.app, "com.openai.chat", "ChatGPT"),
        Rule(.app, "com.openai.codex", "Codex / ChatGPT"),
        Rule(.app, "com.anthropic.claudefordesktop", "Claude"),
        Rule(.app, "com.deepseek.dsh", "DeepSeek Harness"),
        Rule(.app, "com.t3tools.t3code", "T3 Code"),
        Rule(.cli, "codex", "Codex CLI"),
        Rule(.cli, "claude", "Claude Code"),
        Rule(.cli, "gemini", "Gemini CLI"),
        Rule(.cli, "aider", "Aider"),
        Rule(.cli, "opencode", "OpenCode")
    ]
}

public struct Preferences: Codable {
    public var days: Set<Int> = []
    public var ignored: Set<String> = []
    public var custom: [Rule] = []
    public var pausedUntil = Date.distantPast
    public var allowedUntil: [String: Date]?
    public var quitRules: Set<String>?
    public func quits(_ rule: Rule) -> Bool { rule.kind == .app && quitRules?.contains(rule.id) == true }
    public mutating func setQuit(_ enabled: Bool, for rule: Rule) {
        guard rule.kind == .app else { return }
        var ids = quitRules ?? []
        if enabled { ids.insert(rule.id) } else { ids.remove(rule.id) }
        quitRules = ids
    }
    public init() {}
    public var rules: [Rule] { Rule.defaults + custom }
    public func scheduled(_ date: Date, calendar: Calendar = .current) -> Bool {
        days.contains(calendar.component(.weekday, from: date))
    }
}

public struct Gate {
    private var previous: Set<String>?
    private var last = [String: Date]()
    public init() {}

    // Only newly observed terminal processes count. Background helpers never enter this set.
    public mutating func launches(_ processes: [String: String]) -> Set<String> {
        defer { previous = Set(processes.keys) }
        guard let previous else { return [] }
        return Set(processes.filter { !previous.contains($0.key) }.values)
    }

    public mutating func remind(_ rule: Rule, _ prefs: Preferences, now: Date = Date()) -> Bool {
        guard prefs.restricted(rule, at: now),
              now.timeIntervalSince(last[rule.id] ?? .distantPast) >= 1800 else { return false }
        last[rule.id] = now
        return true
    }
}

public enum Allowance: String, CaseIterable {
    case five = "5 分钟", thirty = "30 分钟", today = "今天剩余时间"

    public func end(from start: Date, calendar: Calendar = .current) -> Date {
        switch self {
        case .five: return start.addingTimeInterval(300)
        case .thirty: return start.addingTimeInterval(1800)
        case .today: return calendar.dateInterval(of: .day, for: start)!.end
        }
    }
}

extension Preferences {
    public func restricted(_ rule: Rule, at date: Date) -> Bool {
        scheduled(date) && date >= pausedUntil && !ignored.contains(rule.id)
            && (allowedUntil?[rule.id] ?? .distantPast) <= date
    }
    public mutating func allow(_ rule: Rule, for duration: Allowance?, now: Date = Date()) {
        var grants = (allowedUntil ?? [:]).filter { $0.value > now }
        grants[rule.id] = duration?.end(from: now)
        allowedUntil = grants
    }
}
