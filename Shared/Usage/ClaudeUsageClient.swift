import Foundation

enum UsageError: LocalizedError, Equatable {
    case notInstalled(String)
    case timedOut
    case commandFailed(String)
    case unexpectedOutput

    var errorDescription: String? {
        switch self {
        case .notInstalled(let name): "找不到 \(name)，请先安装"
        case .timedOut: "查询超时"
        case .commandFailed(let message): "查询失败：\(message)"
        case .unexpectedOutput: "无法识别返回的用量信息"
        }
    }
}

/// Reads plan usage by running the installed `claude` binary. Claude Code does its
/// own authentication, so this app never touches the account's credentials.
/// `/usage` is a local command: it makes no model request and uses no tokens.
struct ClaudeUsageClient: Sendable {
    private struct Response: Decodable {
        var is_error: Bool
        var result: String?
    }

    static let arguments = [
        "-p", "/usage",
        "--output-format", "json",
        "--no-session-persistence",
        "--strict-mcp-config",
        "--settings", #"{"disableAllHooks":true}"#,
    ]

    var timeout: TimeInterval = 30

    func fetch() async throws -> UsageSnapshot {
        let timeout = timeout
        let data = try await withCheckedThrowingContinuation { continuation in
            DispatchQueue.global(qos: .utility).async {
                continuation.resume(with: Result { try Self.run(timeout: timeout) })
            }
        }
        return try Self.decode(data)
    }

    static func decode(_ data: Data) throws -> UsageSnapshot {
        guard let response = try? JSONDecoder().decode(Response.self, from: data) else {
            throw UsageError.unexpectedOutput
        }
        let text = response.result ?? ""
        if response.is_error { throw UsageError.commandFailed(String(text.prefix(200))) }
        guard let snapshot = UsageSnapshot(usageText: text) else { throw UsageError.unexpectedOutput }
        return snapshot
    }

    /// Apps opened from Finder don't inherit the shell's PATH, so check the usual install locations.
    private static func locateClaude() -> URL? {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        return [
            "\(home)/.local/bin/claude",
            "/opt/homebrew/bin/claude",
            "/usr/local/bin/claude",
            "\(home)/.claude/local/claude",
        ]
        .first(where: FileManager.default.isExecutableFile(atPath:))
        .map { URL(filePath: $0) }
    }

    private static func run(timeout: TimeInterval) throws -> Data {
        guard let claude = locateClaude() else { throw UsageError.notInstalled("Claude Code") }

        // A fixed, empty folder keeps project settings and CLAUDE.md files out of the query.
        let folder = URL.applicationSupportDirectory.appending(path: "MacWidgets/ClaudeUsage", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)

        let process = Process()
        let output = Pipe()
        process.executableURL = claude
        process.arguments = arguments
        process.currentDirectoryURL = folder
        process.standardInput = FileHandle.nullDevice
        process.standardOutput = output
        process.standardError = FileHandle.nullDevice
        try process.run()

        let pid = process.processIdentifier
        let watchdog = DispatchWorkItem { kill(pid, SIGTERM) }
        DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + timeout, execute: watchdog)

        let data = output.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        watchdog.cancel()

        if process.terminationReason == .uncaughtSignal { throw UsageError.timedOut }
        // Failures are also reported as JSON on stdout; decode() turns those into a message.
        if data.isEmpty { throw UsageError.commandFailed("退出码 \(process.terminationStatus)") }
        return data
    }
}
