import Foundation

/// The wording on the widget.
enum UsageText {
    /// "6 天后", or "2 小时后" within a day. Days and hours are rounded to the nearest.
    static func reset(_ date: Date, at now: Date) -> String {
        let minutes = Int((date.timeIntervalSince(now) / 60).rounded(.up))
        return switch minutes {
        case ..<1: "已重置"
        case ..<60: "\(minutes) 分钟后"
        case ..<(24 * 60): "\(Int((Double(minutes) / 60).rounded())) 小时后"
        default: "\(Int((Double(minutes) / (24 * 60)).rounded())) 天后"
        }
    }
}

extension UsageSnapshot.Window {
    /// Once the window has reset, the old percentage no longer applies.
    func percentUsed(at now: Date) -> Int {
        if let resets, resets <= now { 0 } else { percentUsed }
    }
}
