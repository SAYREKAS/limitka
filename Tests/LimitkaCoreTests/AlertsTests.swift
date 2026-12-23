import XCTest
@testable import LimitkaCore

final class AlertsTests: XCTestCase {
    private let start = Date(timeIntervalSince1970: 1_798_000_000)
    private var tracker = AlertTracker()
    private var settings = AlertSettings()

    /// A reading `hours` after the start of a window that began `windowStart` hours after `start`.
    private func read(_ used: Double, at hours: Double, windowStart: Double = 0,
                      _ kind: WindowKind = .fiveHour) -> [Alert] {
        let now = start.addingTimeInterval((windowStart + hours) * 3600)
        let reset = start.addingTimeInterval(windowStart * 3600 + kind.duration)
        let pace = Pace(kind: kind, window: .init(usedPercent: used, resetsAt: reset), now: now)!
        return tracker.read(pace, settings: settings, now: now)
    }

    private func used(_ alerts: [Alert]) -> [Int] {
        alerts.compactMap { if case .used(_, let percent, _) = $0 { percent } else { nil } }
    }

    func testEverythingIsOffAtFirst() {
        XCTAssertFalse(settings.isAnyOn)
        XCTAssertEqual(read(10, at: 1), [])
        XCTAssertEqual(read(100, at: 1.1), [])
    }

    func testEachThresholdComesOnce() {
        settings.fiveHour.isOn = true
        XCTAssertEqual(used(read(10, at: 1)), [])
        XCTAssertEqual(used(read(25, at: 1.1)), [25])
        XCTAssertEqual(used(read(24, at: 1.2)), [])
        XCTAssertEqual(used(read(26, at: 1.3)), [])
        // Two thresholds in one step give one alert.
        XCTAssertEqual(used(read(80, at: 2)), [80])
        XCTAssertEqual(used(read(100, at: 3)), [100])
        XCTAssertEqual(used(read(100, at: 4)), [])
    }

    func testOldUsageIsNotReported() {
        XCTAssertEqual(read(60, at: 1), [])
        settings.fiveHour.isOn = true
        XCTAssertEqual(read(61, at: 1.1), [])
        settings.fiveHour.thresholds = [40, 62]
        XCTAssertEqual(used(read(62, at: 1.2)), [62])
    }

    func testThresholdsStartAgainInANewWindow() {
        settings.fiveHour.isOn = true
        _ = read(90, at: 4)
        XCTAssertEqual(used(read(30, at: 1, windowStart: 6)), [30])
    }

    func testLimitsAreSeparate() {
        settings.sevenDay.isOn = true
        _ = read(10, at: 1, .fiveHour)
        _ = read(10, at: 1, .sevenDay)
        XCTAssertEqual(read(60, at: 2, .fiveHour), [])
        XCTAssertEqual(used(read(60, at: 2, .sevenDay)), [60])
    }

    func testPaceAlertComesAgainOnlyAfterBeingOnPace() {
        settings.pace = true
        _ = read(20, at: 1)
        XCTAssertEqual(read(29, at: 1), [])
        guard case .overPace(.fiveHour, 12, let back?)? = read(32, at: 1).first else {
            return XCTFail("no pace alert")
        }
        XCTAssertEqual(back.timeIntervalSince(start), 1.6 * 3600, accuracy: 1)
        XCTAssertEqual(read(40, at: 1.1), [])
        XCTAssertEqual(read(40, at: 2), [])
        XCTAssertEqual(read(55, at: 2).count, 1)
    }

    func testNoPaceAlertInTheFirstMinutes() {
        settings.pace = true
        _ = read(5, at: 4)
        XCTAssertEqual(read(15, at: 0.1, windowStart: 6), [])
    }

    func testResetComesOnceAndOnlyAfterEnoughUsage() {
        settings.reset = true
        func check(at hours: Double) -> [Alert] {
            tracker.checkResets(settings: settings, now: start.addingTimeInterval(hours * 3600))
        }
        _ = read(85, at: 4)
        XCTAssertEqual(check(at: 4.9), [])
        XCTAssertEqual(check(at: 5), [.reset(.fiveHour)])
        XCTAssertEqual(check(at: 5.1), [])
        XCTAssertEqual(read(30, at: 1, windowStart: 6), [])
        XCTAssertEqual(check(at: 11), [])
    }

    func testResetThatIsFirstSeenInANewReading() {
        settings.reset = true
        _ = read(85, at: 4)
        XCTAssertEqual(read(1, at: 0.5, windowStart: 5), [.reset(.fiveHour)])
    }

    func testOldResetIsNotReported() {
        settings.reset = true
        _ = read(85, at: 4)
        XCTAssertEqual(read(1, at: 0.5, windowStart: 12), [])
    }

    func testSpareReminder() {
        settings.spare = true
        _ = read(30, at: 100, .sevenDay)
        XCTAssertEqual(read(50, at: 143, .sevenDay), [])
        guard case .spare(50, _)? = read(50, at: 144, .sevenDay).first else { return XCTFail("no reminder") }
        XCTAssertEqual(read(50, at: 150, .sevenDay), [])
        // Not enough left in the next week, and never for the 5-hour window.
        XCTAssertEqual(read(70, at: 150, windowStart: 168, .sevenDay), [])
        _ = read(5, at: 1, .fiveHour)
        XCTAssertEqual(read(5, at: 4, .fiveHour), [])
    }

    func testStateSurvivesARestart() throws {
        settings.fiveHour.isOn = true
        _ = read(60, at: 1)
        tracker = try JSONDecoder().decode(AlertTracker.self, from: JSONEncoder().encode(tracker))
        XCTAssertEqual(read(61, at: 1.1), [])
        XCTAssertEqual(used(read(75, at: 1.2)), [75])
    }

    func testSuggestsAThresholdInTheWidestGap() {
        func suggestion(_ thresholds: [Int]) -> Int? {
            AlertSettings.Usage(thresholds: thresholds).suggestedThreshold
        }
        XCTAssertEqual(suggestion([]), 50)
        XCTAssertEqual(suggestion([25, 50, 75, 100]), 85)
        XCTAssertEqual(suggestion([100, 50]), 75)
        XCTAssertEqual(suggestion([90]), 45)
        XCTAssertEqual(suggestion(Array(1...96)), 98)
        XCTAssertNil(suggestion(Array(1...100)))
    }

    func testTidiesThresholds() {
        settings.fiveHour.thresholds = [80, 20, 80]
        settings.fiveHour.tidy()
        XCTAssertEqual(settings.fiveHour.thresholds, [20, 80])
    }
}
