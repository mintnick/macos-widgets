import AppIntents
import Foundation

/// The refresh button. Asks the app to query, then waits for the result, because the system redraws
/// the widget as soon as this returns.
struct RefreshUsageIntent: AppIntent {
    static let title: LocalizedStringResource = "刷新 Claude 用量"
    static let isDiscoverable = false

    func perform() async throws -> some IntentResult {
        let previous = UsageReport.load()?.attempted
        DistributedNotificationCenter.default().postNotificationName(
            UsageReport.refreshRequest, object: nil, userInfo: nil, deliverImmediately: true)
        // A query takes about 3 seconds. No answer means the app isn't running.
        for _ in 0..<40 {
            try await Task.sleep(for: .milliseconds(300))
            if UsageReport.load()?.attempted != previous { break }
        }
        return .result()
    }
}
