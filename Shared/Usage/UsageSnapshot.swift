import Foundation

/// Plan usage of one service.
struct UsageSnapshot: Codable, Equatable, Sendable {
    struct Window: Codable, Equatable, Sendable {
        var percentUsed: Int
        var resets: Date?
    }

    /// Nil when the plan has no such limit.
    var fiveHour: Window?
    var weekly: Window?
}

extension UsageSnapshot {
    /// Parses the output of Claude Code's `/usage` command, with lines such as
    /// `Current session: 3% used · 18m of 5h · resets Dec 25 at 6:50pm (Pacific/Auckland)`.
    /// Returns nil unless both windows are present, so a wording change shows up
    /// as an error instead of a wrong number.
    init?(usageText: String, now: Date = .now) {
        let lines = usageText.split(whereSeparator: \.isNewline)

        func window(_ label: String) -> Window? {
            guard let line = lines.first(where: { $0.hasPrefix(label) }),
                  let match = line.firstMatch(of: /:\s*(\d+(?:\.\d+)?)% used/),
                  let percent = Double(match.1)
            else { return nil }
            return Window(percentUsed: Int(percent.rounded()), resets: Self.resetDate(in: line, now: now))
        }

        guard let fiveHour = window("Current session"),
              let weekly = window("Current week (all models)")
        else { return nil }
        self.init(fiveHour: fiveHour, weekly: weekly)
    }

    /// The text has no year, and may have no day: takes the first such time from an hour ago onwards,
    /// so a window that has only just reset isn't read as next year.
    private static func resetDate(in line: Substring, now: Date) -> Date? {
        let pattern = /resets (?:([A-Z][a-z]{2}) (\d+)(?: at |, ))?(\d+)(?::(\d+))?(am|pm)(?: \(([^)]+)\))?/
        guard let match = line.firstMatch(of: pattern), let hour = Int(match.3) else { return nil }

        var time = DateComponents(
            hour: hour % 12 + (match.5 == "pm" ? 12 : 0), minute: match.4.flatMap { Int($0) } ?? 0)
        if let name = match.1, let day = match.2 {
            let months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
            guard let month = months.firstIndex(of: String(name)) else { return nil }
            time.month = month + 1
            time.day = Int(day)
        }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = match.6.flatMap { TimeZone(identifier: String($0)) } ?? .current
        return calendar.nextDate(after: now.addingTimeInterval(-60 * 60), matching: time, matchingPolicy: .nextTime)
    }
}
