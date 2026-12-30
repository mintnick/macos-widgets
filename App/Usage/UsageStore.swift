import Foundation
import Observation
import WidgetKit

/// Queries Claude and ChatGPT usage for the desktop widget.
@MainActor
@Observable
final class UsageStore {
    static let refreshChoices = [5, 10, 15, 30, 60]
    /// Refresh only when asked to.
    static let manualOnly = 0

    private(set) var reports = UsageReport.loadAll()
    private(set) var isRefreshing = false

    var refreshMinutes: Int {
        didSet {
            guard refreshMinutes != oldValue else { return }
            UserDefaults.standard.set(refreshMinutes, forKey: Self.refreshMinutesKey)
            restartPolling()
        }
    }

    private static let refreshMinutesKey = "claudeUsage.refreshMinutes"
    private var polling: Task<Void, Never>?

    init() {
        let minutes = UserDefaults.standard.object(forKey: Self.refreshMinutesKey) as? Int
        refreshMinutes = minutes.flatMap { ([Self.manualOnly] + Self.refreshChoices).contains($0) ? $0 : nil } ?? 15
        restartPolling()
    }

    func refresh() async {
        guard !isRefreshing else { return }
        isRefreshing = true
        defer { isRefreshing = false }

        let old = reports
        async let claude: Void = update(.claude) { try await ClaudeUsageClient().fetch() }
        async let chatGPT: Void = update(.chatGPT) { try await ChatGPTUsageClient().fetch() }
        _ = await (claude, chatGPT)
        // Redrawing the widget is the costly part, so only when it would look different.
        let isUnchanged = UsageService.allCases.allSatisfy { service in
            guard let before = old[service], let after = reports[service] else { return false }
            return after.looksSame(as: before)
        }
        guard !isUnchanged else { return }
        WidgetCenter.shared.reloadTimelines(ofKind: UsageReport.widgetKind)
    }

    private func update(_ service: UsageService, fetch: @Sendable () async throws -> UsageSnapshot) async {
        var new = reports[service] ?? UsageReport(attempted: .now)
        do {
            new.snapshot = try await fetch()
            new.updated = .now
            new.errorMessage = nil
        } catch {
            new.errorMessage = error.localizedDescription
        }
        new.attempted = .now
        do {
            try new.save(to: UsageReport.file(for: service))
        } catch {
            new.errorMessage = "无法保存用量：\(error.localizedDescription)"
        }
        reports[service] = new
    }

    private func restartPolling() {
        polling?.cancel()
        guard refreshMinutes != Self.manualOnly else { return }
        let interval = Duration.seconds(refreshMinutes * 60)
        polling = Task { [weak self] in
            var failedBefore = false
            while !Task.isCancelled {
                await self?.refresh()
                // Try once more soon: right after waking, the network may not be up yet.
                let failed = self?.reports.values.contains { $0.errorMessage != nil } ?? false
                try? await Task.sleep(for: failed && !failedBefore ? .seconds(60) : interval)
                failedBefore = failed
            }
        }
    }
}
