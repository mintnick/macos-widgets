import Foundation
import Observation

@MainActor
@Observable
final class UsageStore {
    private(set) var snapshot: UsageSnapshot?
    private(set) var lastUpdated: Date?
    private(set) var errorMessage: String?
    private(set) var isRefreshing = false

    // MARK: Settings

    static let refreshChoices = [1, 5, 15, 30]

    /// Also set to false by the system when the user drags the item out of the menu bar.
    var isShown: Bool {
        didSet {
            guard isShown != oldValue else { return }
            defaults.set(isShown, forKey: Key.isShown)
            restartPolling()
        }
    }

    var refreshMinutes: Int {
        didSet {
            guard refreshMinutes != oldValue else { return }
            defaults.set(refreshMinutes, forKey: Key.refreshMinutes)
            restartPolling()
        }
    }

    var display: UsageDisplay {
        didSet { defaults.set(display.rawValue, forKey: Key.display) }
    }

    private enum Key {
        static let isShown = "claudeUsage.isShown"
        static let refreshMinutes = "claudeUsage.refreshMinutes"
        static let display = "claudeUsage.display"
    }

    private let defaults = UserDefaults.standard
    private let client = UsageClient()
    private var polling: Task<Void, Never>?

    init() {
        isShown = defaults.object(forKey: Key.isShown) as? Bool ?? true
        let minutes = defaults.integer(forKey: Key.refreshMinutes)
        refreshMinutes = Self.refreshChoices.contains(minutes) ? minutes : 5
        display = defaults.string(forKey: Key.display).flatMap(UsageDisplay.init) ?? .both
        restartPolling()
    }

    /// The warning sign means the numbers may be out of date.
    var menuBarTitle: String {
        display.title(for: snapshot) + (errorMessage == nil ? "" : " ⚠︎")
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

    /// Nothing is queried while the item is hidden.
    private func restartPolling() {
        polling?.cancel()
        guard isShown else { return }
        let interval = Duration.seconds(refreshMinutes * 60)
        polling = Task { [weak self] in
            while !Task.isCancelled {
                await self?.refresh()
                try? await Task.sleep(for: interval)
            }
        }
    }
}
