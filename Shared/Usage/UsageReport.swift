import Foundation

enum UsageService: String, CaseIterable, Sendable {
    case claude, chatGPT

    var name: String {
        switch self {
        case .claude: "Claude"
        case .chatGPT: "ChatGPT"
        }
    }

    fileprivate var fileName: String {
        switch self {
        case .claude: "claude-usage.json"
        case .chatGPT: "chatgpt-usage.json"
        }
    }
}

/// What the app last found out about one service, saved for the desktop widget, which is sandboxed
/// and can't run the queries itself.
struct UsageReport: Codable, Equatable, Sendable {
    /// The last good numbers, kept when a later query fails.
    var snapshot: UsageSnapshot?
    var updated: Date?
    var attempted: Date
    var errorMessage: String?

    /// From when it only showed Claude. Changing it would remove the widget from the desktop.
    static let widgetKind = "ClaudeUsage"

    /// In the real home folder, which isn't what a sandboxed process gets from `FileManager`.
    /// The widget is allowed to read this folder in `WidgetExtension.entitlements`.
    static func file(for service: UsageService) -> URL {
        let home = getpwuid(getuid()).map { String(cString: $0.pointee.pw_dir) } ?? NSHomeDirectory()
        return URL(filePath: home).appending(path: "Library/Application Support/MacWidgets/\(service.fileName)")
    }

    static func loadAll() -> [UsageService: UsageReport] {
        Dictionary(uniqueKeysWithValues: UsageService.allCases.compactMap { service in
            load(from: file(for: service)).map { (service, $0) }
        })
    }

    static func load(from file: URL) -> UsageReport? {
        (try? Data(contentsOf: file)).flatMap { try? JSONDecoder().decode(UsageReport.self, from: $0) }
    }

    func save(to file: URL) throws {
        try FileManager.default.createDirectory(
            at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(self).write(to: file, options: .atomic)
    }
}
