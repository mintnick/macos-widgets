import Foundation

/// What one clock shows at a given moment.
struct ClockReading: Equatable, Sendable {
    /// "13:05", or "1:05" on a 12-hour clock. Follows the widget's option, not the system setting.
    let time: String
    /// "上午" or "下午" on a 12-hour clock.
    let halfOfDay: String?
    /// Calendar days ahead of (+) or behind (−) the Mac's own date.
    let dayOffset: Int

    init(at date: Date, in timeZone: TimeZone, style: HourStyle = .twentyFour, localTimeZone: TimeZone = .current) {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let there = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: date)
        let (hour, minute) = (there.hour ?? 0, there.minute ?? 0)
        switch style {
        case .twentyFour:
            time = String(format: "%02d:%02d", hour, minute)
            halfOfDay = nil
        case .twelve:
            time = String(format: "%d:%02d", (hour + 11) % 12 + 1, minute)
            halfOfDay = hour < 12 ? "上午" : "下午"
        }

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

/// The raw values are the option's choices, saved in each widget's configuration.
enum HourStyle: String, CaseIterable, Sendable {
    case twentyFour = "24 小时制"
    case twelve = "12 小时制"
}

/// How a clock is labelled. The raw values are saved like those of `HourStyle`.
enum LabelStyle: String, CaseIterable, Sendable {
    case name = "名字"
    case code = "代码"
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
