import Foundation

/// When the widget needs a new picture.
enum UsageTimeline {
    /// The widget asks for a new timeline this often.
    static let renewal: TimeInterval = 60 * 60

    /// To the minute until some time after the renewal, which can be late. Then every ten minutes for
    /// the rest of the day, as those are only seen if the renewal never comes.
    private static let minutes = Array(1..<90) + Array(stride(from: 90, to: 24 * 60, by: 10))

    /// `date` itself, then the moments at which a percentage or the wording has changed.
    /// Drawing is what costs time, and most moments look the same as the one before.
    static func redraws(of reports: [UsageService: UsageReport], from date: Date) -> [Date] {
        let windows = UsageService.allCases.flatMap { service in
            [reports[service]?.snapshot?.fiveHour, reports[service]?.snapshot?.weekly].compactMap(\.self)
        }
        func content(at moment: Date) -> [String] {
            windows.map { window in
                "\(window.percentUsed(at: moment)) \(window.resets.map { UsageText.reset($0, at: moment) } ?? "")"
            }
        }

        var shown = content(at: date)
        return [date] + minutes.compactMap { minute in
            let moment = date.addingTimeInterval(Double(minute) * 60)
            let next = content(at: moment)
            guard next != shown else { return nil }
            shown = next
            return moment
        }
    }
}

extension UsageReport {
    /// Whether the widget shows the same for both, now and later. It doesn't show when they were read.
    func looksSame(as other: UsageReport) -> Bool {
        snapshot == other.snapshot && (errorMessage == nil) == (other.errorMessage == nil)
    }
}
