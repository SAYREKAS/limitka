import Foundation

/// Gets the plan limits from the Claude Code that is installed on this Mac, with its
/// `/usage` command. The command sends nothing to a model, so it uses no tokens and
/// starts no 5-hour window. Limitka itself never sees the sign-in token.
public struct ClaudeCode: Sendable {
    public enum Failure: Error, Equatable {
        case notFound
        /// Claude Code ran, but gave no usage report: it is signed out or too old.
        case noLimits
        /// The report came without limits. Anthropic does this for a while after too many
        /// requests, and always for an account without plan limits.
        case unavailable
        case failed(String)
    }

    public let executable: URL

    public init(executable: URL) {
        self.executable = executable
    }

    public static func find(chosenPath: String? = nil,
                            home: URL = FileManager.default.homeDirectoryForCurrentUser) -> ClaudeCode? {
        let candidates: [String?] = [
            chosenPath,
            home.appendingPathComponent(".local/bin/claude").path,
            home.appendingPathComponent(".claude/local/claude").path,
            "/opt/homebrew/bin/claude",
            "/usr/local/bin/claude",
        ]
        return candidates.compactMap { $0 }
            .first(where: FileManager.default.isExecutableFile)
            .map { ClaudeCode(executable: URL(fileURLWithPath: $0)) }
    }

    public func limits(timeout: TimeInterval = 30) async throws -> Limits {
        try await withCheckedThrowingContinuation { continuation in
            DispatchQueue.global(qos: .utility).async {
                continuation.resume(with: Result { try run(timeout: timeout) })
            }
        }
    }

    private func run(timeout: TimeInterval) throws -> Limits {
        let process = Process()
        process.executableURL = executable
        // No settings, tools, MCP servers or saved session: only the command's answer.
        process.arguments = [
            "-p", "/usage", "--output-format", "stream-json", "--verbose",
            "--no-session-persistence", "--strict-mcp-config", "--setting-sources", "", "--tools", "",
        ]
        process.currentDirectoryURL = FileManager.default.temporaryDirectory
        // An app opened from Finder has a short PATH, and an npm install needs node.
        var environment = ProcessInfo.processInfo.environment
        environment["PATH"] = [executable.deletingLastPathComponent().path, "/opt/homebrew/bin",
                               "/usr/local/bin", "/usr/bin", "/bin"].joined(separator: ":")
        process.environment = environment

        // A file, not a pipe: a process that Claude Code leaves behind would hold a pipe
        // open, and the read would outlast the timeout.
        let file = FileManager.default.temporaryDirectory
            .appendingPathComponent("limitka-\(UUID().uuidString)")
        guard FileManager.default.createFile(atPath: file.path, contents: nil,
                                             attributes: [.posixPermissions: 0o600]) else {
            throw Failure.failed("no temporary file")
        }
        defer { try? FileManager.default.removeItem(at: file) }
        let output = try FileHandle(forUpdating: file)
        defer { try? output.close() }
        process.standardInput = FileHandle.nullDevice
        process.standardOutput = output
        process.standardError = FileHandle.nullDevice
        do { try process.run() } catch { throw Failure.failed(error.localizedDescription) }

        // SIGTERM is not enough: a process started from a dispatch thread can have it blocked.
        let watchdog = DispatchSource.makeTimerSource(queue: .global(qos: .utility))
        watchdog.setEventHandler { if process.isRunning { kill(process.processIdentifier, SIGKILL) } }
        watchdog.schedule(deadline: .now() + timeout)
        watchdog.activate()
        defer { watchdog.cancel() }
        process.waitUntilExit()
        try output.seek(toOffset: 0)
        // The answer is a few kilobytes.
        let data = try output.read(upToCount: 1 << 20) ?? Data()

        if let limits = try Self.parse(data) { return limits }
        if process.terminationReason == .uncaughtSignal || process.terminationStatus != 0 {
            throw Failure.failed("claude: \(process.terminationStatus)")
        }
        throw Failure.noLimits
    }

    /// Finds `usage_report` in the JSON lines. A window that is not running has no
    /// reset time and stays nil in the result. Returns nil if there is no report.
    static func parse(_ output: Data) throws -> Limits? {
        struct Line: Decodable {
            struct Report: Decodable {
                struct RateLimits: Decodable { var limits: [Row]? }
                struct Row: Decodable {
                    var kind: String
                    var percent: Double
                    var resets_at: String?
                }
                var rate_limits: RateLimits?
            }
            var usage_report: Report?
        }
        let decoder = JSONDecoder()
        for line in output.split(separator: UInt8(ascii: "\n")) {
            guard let report = (try? decoder.decode(Line.self, from: Data(line)))?.usage_report
            else { continue }
            guard let rows = report.rate_limits?.limits else { throw Failure.unavailable }
            func window(_ kind: String) -> LimitWindow? {
                guard let row = rows.first(where: { $0.kind == kind }),
                      let reset = row.resets_at.flatMap(date) else { return nil }
                return LimitWindow(usedPercent: row.percent, resetsAt: reset)
            }
            return Limits(fiveHour: window("session"), sevenDay: window("weekly_all"))
        }
        return nil
    }

    private static func date(_ text: String) -> Date? {
        // ISO8601DateFormatter takes at most three fraction digits; they don't matter here.
        let whole = text.replacingOccurrences(of: #"\.\d+"#, with: "", options: .regularExpression)
        return ISO8601DateFormatter().date(from: whole)
    }
}
