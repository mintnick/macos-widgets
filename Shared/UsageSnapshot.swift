import Foundation

/// Plan usage as reported by Claude Code's `/usage` command.
struct UsageSnapshot: Equatable, Sendable {
    struct Window: Equatable, Sendable {
        var percentUsed: Int
        /// Reset time exactly as Claude Code words it, without the time zone.
        var resets: String?

        var level: Level {
            switch percentUsed {
            case ..<50: .low
            case ..<80: .medium
            default: .high
            }
        }
    }

    enum Level: Sendable {
        case low, medium, high
    }

    var fiveHour: Window
    var weekly: Window
}

extension UsageSnapshot {
    /// Parses lines such as
    /// `Current session: 3% used · 18m of 5h · resets Dec 25 at 6:50pm (Pacific/Auckland)`.
    /// Returns nil unless both windows are present, so a wording change shows up
    /// as an error instead of a wrong number.
    init?(usageText: String) {
        let lines = usageText.split(whereSeparator: \.isNewline)

        func window(_ label: String) -> Window? {
            guard let line = lines.first(where: { $0.hasPrefix(label) }),
                  let match = line.firstMatch(of: /:\s*(\d+(?:\.\d+)?)% used/),
                  let percent = Double(match.1)
            else { return nil }
            let resets = line.firstMatch(of: /resets ([^·(]+)/)
                .map { $0.1.trimmingCharacters(in: .whitespaces) }
            return Window(percentUsed: Int(percent.rounded()), resets: resets)
        }

        guard let fiveHour = window("Current session"),
              let weekly = window("Current week (all models)")
        else { return nil }
        self.init(fiveHour: fiveHour, weekly: weekly)
    }
}
