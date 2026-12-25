/// Which numbers the menu bar shows.
enum UsageDisplay: String, CaseIterable, Sendable {
    case both, fiveHour, weekly

    /// With both windows, the 5-hour percentage comes first.
    func title(for snapshot: UsageSnapshot?) -> String {
        func text(_ window: UsageSnapshot.Window?) -> String {
            window.map { "\($0.percentUsed)%" } ?? "–%"
        }
        return switch self {
        case .both: "\(text(snapshot?.fiveHour)) · \(text(snapshot?.weekly))"
        case .fiveHour: text(snapshot?.fiveHour)
        case .weekly: text(snapshot?.weekly)
        }
    }
}
