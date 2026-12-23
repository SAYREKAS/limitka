import XCTest
@testable import LimitkaCore

final class ClaudeCodeTests: XCTestCase {
    private var dir: URL!

    override func setUpWithError() throws {
        dir = FileManager.default.temporaryDirectory.appendingPathComponent("limitka \(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    }

    override func tearDown() { try? FileManager.default.removeItem(at: dir) }

    private func fakeClaude(_ script: String) throws -> ClaudeCode {
        let file = dir.appendingPathComponent("claude")
        try Data("#!/bin/sh\n\(script)\n".utf8).write(to: file)
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: file.path)
        return ClaudeCode(executable: file)
    }

    private let report = #"""
    {"type":"system","subtype":"init"}
    {"type":"assistant","usage_report":{"session":{},"rate_limits":{"limits":[{"kind":"session","group":"session","percent":58,"resets_at":"2026-12-22T22:50:00.123456+00:00","severity":"normal","is_active":true},{"kind":"weekly_all","group":"weekly","percent":39,"resets_at":"2026-12-24T12:00:00Z","severity":"normal","is_active":false},{"kind":"weekly_scoped","group":"weekly","percent":90,"resets_at":null}]}}}
    {"type":"result","num_turns":0}
    """#

    func testReadsTheReport() throws {
        let limits = try XCTUnwrap(try ClaudeCode.parse(Data(report.utf8)))
        XCTAssertEqual(limits.fiveHour, LimitWindow(
            usedPercent: 58, resetsAt: Date(timeIntervalSince1970: 1_797_979_800)))
        XCTAssertEqual(limits.sevenDay, LimitWindow(
            usedPercent: 39, resetsAt: Date(timeIntervalSince1970: 1_798_113_600)))
    }

    func testWindowThatIsNotRunning() throws {
        let line = #"{"usage_report":{"rate_limits":{"limits":[{"kind":"session","percent":0,"resets_at":null}]}}}"#
        XCTAssertEqual(try ClaudeCode.parse(Data(line.utf8)), Limits())
    }

    func testAnswerWithoutLimits() {
        for report in [#"{"rate_limits":null}"#, #"{"rate_limits":{}}"#, "{}"] {
            XCTAssertThrowsError(try ClaudeCode.parse(Data(#"{"usage_report":\#(report)}"#.utf8))) {
                XCTAssertEqual($0 as? ClaudeCode.Failure, .unavailable)
            }
        }
        XCTAssertNil(try ClaudeCode.parse(Data("not json".utf8)))
    }

    func testRunsTheCommand() async throws {
        let claude = try fakeClaude("[ \"$1 $2\" = '-p /usage' ] || exit 9\ncat <<'EOF'\n\(report)\nEOF")
        let limits = try await claude.limits()
        XCTAssertEqual(limits.fiveHour?.usedPercent, 58)
    }

    func testReportsFailures() async throws {
        func failure(_ script: String, timeout: TimeInterval = 10) async throws -> ClaudeCode.Failure? {
            do {
                _ = try await fakeClaude(script).limits(timeout: timeout)
                return nil
            } catch { return error as? ClaudeCode.Failure }
        }
        let signedOut = try await failure("echo '{}'")
        XCTAssertEqual(signedOut, .noLimits)
        let broken = try await failure("exit 3")
        XCTAssertEqual(broken, .failed("claude: 3"))
        let start = Date()
        let stuck = try await failure("exec sleep 20", timeout: 0.5)
        XCTAssertNotNil(stuck)
        XCTAssertLessThan(Date().timeIntervalSince(start), 5)
    }

    // Only on macOS: on Linux, Foundation's Process also waits for the children.
    #if os(macOS)
    func testTimeoutHoldsWhenAChildKeepsTheOutputOpen() async throws {
        let start = Date()
        _ = try? await fakeClaude("sleep 8 &\nexec sleep 8").limits(timeout: 0.5)
        XCTAssertLessThan(Date().timeIntervalSince(start), 5)
    }
    #endif

    func testFindsTheExecutable() throws {
        let bin = dir.appendingPathComponent(".local/bin")
        try FileManager.default.createDirectory(at: bin, withIntermediateDirectories: true)
        let chosen = try fakeClaude("true").executable
        try FileManager.default.copyItem(at: chosen, to: bin.appendingPathComponent("claude"))
        XCTAssertEqual(ClaudeCode.find(chosenPath: chosen.path, home: dir)?.executable.path, chosen.path)
        XCTAssertEqual(ClaudeCode.find(chosenPath: "/missing", home: dir)?.executable.path,
                       bin.appendingPathComponent("claude").path)
    }
}
