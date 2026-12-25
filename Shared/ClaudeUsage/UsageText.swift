import Foundation

/// The wording on the widget.
enum UsageText {
    /// How old the numbers are: "13 分钟".
    static func age(of updated: Date, at now: Date) -> String {
        let minutes = Int(now.timeIntervalSince(updated) / 60)
        return switch minutes {
        case ..<1: "刚刚"
        case ..<60: "\(minutes) 分钟"
        case ..<(24 * 60): "\(minutes / 60) 小时"
        default: "\(minutes / (24 * 60)) 天"
        }
    }

    /// "2 小时后" within a day, otherwise the weekday.
    static func reset(_ date: Date, at now: Date, timeZone: TimeZone = .current) -> String {
        let minutes = Int((date.timeIntervalSince(now) / 60).rounded(.up))
        switch minutes {
        case ..<1: return "已重置"
        case ..<60: return "\(minutes) 分钟后"
        case ..<(24 * 60): return "\(Int((Double(minutes) / 60).rounded())) 小时后"
        default:
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = timeZone
            let names = ["星期日", "星期一", "星期二", "星期三", "星期四", "星期五", "星期六"]
            return names[calendar.component(.weekday, from: date) - 1]
        }
    }
}

extension UsageSnapshot.Window {
    /// Once the window has reset, the old percentage no longer applies.
    func percentUsed(at now: Date) -> Int {
        if let resets, resets <= now { 0 } else { percentUsed }
    }
}
