import Foundation

/// What the app last found out, saved for the desktop widget. The widget is sandboxed and can't run
/// `claude` itself: it only reads this file, and asks the app to refresh.
struct UsageReport: Codable, Equatable, Sendable {
    /// The last good numbers, kept when a later query fails.
    var snapshot: UsageSnapshot?
    var updated: Date?
    var attempted: Date
    var errorMessage: String?

    /// Posted by the widget's refresh button. A sandboxed sender can't attach any data to it.
    static let refreshRequest = Notification.Name("local.macos-widgets.claudeUsage.refresh")
    static let widgetKind = "ClaudeUsage"

    /// In the real home folder, which isn't what a sandboxed process gets from `FileManager`.
    /// The widget is allowed to read this folder in `WidgetExtension.entitlements`.
    static var file: URL {
        let home = getpwuid(getuid()).map { String(cString: $0.pointee.pw_dir) } ?? NSHomeDirectory()
        return URL(filePath: home).appending(path: "Library/Application Support/MacWidgets/claude-usage.json")
    }

    static func load(from file: URL = file) -> UsageReport? {
        (try? Data(contentsOf: file)).flatMap { try? JSONDecoder().decode(UsageReport.self, from: $0) }
    }

    func save(to file: URL = file) throws {
        try FileManager.default.createDirectory(
            at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(self).write(to: file, options: .atomic)
    }
}
