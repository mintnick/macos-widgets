import Foundation
import Observation

@MainActor
@Observable
final class UsageStore {
    private(set) var snapshot: UsageSnapshot?
    private(set) var lastUpdated: Date?
    private(set) var errorMessage: String?
    private(set) var isRefreshing = false

    private let client = UsageClient()
    private static let interval: Duration = .seconds(5 * 60)

    init() {
        Task { [weak self] in
            while let self {
                await self.refresh()
                try? await Task.sleep(for: Self.interval)
            }
        }
    }

    /// 5-hour percentage first, then weekly. The warning sign means the numbers may be out of date.
    var menuBarTitle: String {
        let numbers = snapshot.map { "\($0.fiveHour.percentUsed)% · \($0.weekly.percentUsed)%" } ?? "–% · –%"
        return errorMessage == nil ? numbers : "\(numbers) ⚠︎"
    }

    func refresh() async {
        guard !isRefreshing else { return }
        isRefreshing = true
        defer { isRefreshing = false }
        do {
            snapshot = try await client.fetch()
            lastUpdated = .now
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func refreshIfStale() async {
        if let lastUpdated, Date.now.timeIntervalSince(lastUpdated) < 60 { return }
        await refresh()
    }
}
