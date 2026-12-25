import Foundation

/// What one clock shows at a given moment.
struct ClockReading: Equatable, Sendable {
    /// Always 24-hour, whatever the system setting.
    let time: String
    /// Calendar days ahead of (+) or behind (−) the Mac's own date.
    let dayOffset: Int

    init(at date: Date, in timeZone: TimeZone, localTimeZone: TimeZone = .current) {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let there = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: date)
        time = String(format: "%02d:%02d", there.hour ?? 0, there.minute ?? 0)

        calendar.timeZone = localTimeZone
        let here = calendar.dateComponents([.year, .month, .day], from: date)

        // Compare the two dates in one zone, so the difference is in whole days.
        calendar.timeZone = .gmt
        let thereDay = calendar.date(from: DateComponents(year: there.year, month: there.month, day: there.day))
        let hereDay = calendar.date(from: here)
        dayOffset = if let thereDay, let hereDay {
            calendar.dateComponents([.day], from: hereDay, to: thereDay).day ?? 0
        } else {
            0
        }
    }
}

/// When the widget redraws.
enum ClockSchedule {
    /// `date` itself, then the start of each following minute.
    static func minutes(from date: Date, count: Int) -> [Date] {
        let thisMinute = (date.timeIntervalSinceReferenceDate / 60).rounded(.down) * 60
        return [date] + (1..<max(count, 1)).map {
            Date(timeIntervalSinceReferenceDate: thisMinute + Double($0) * 60)
        }
    }
}
