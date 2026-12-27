import XCTest
@testable import LimitkaCore

final class ScheduleTests: XCTestCase {
    func testNeverAsksMoreOftenThanEveryFiveMinutes() {
        XCTAssertEqual(Schedule.interval(updateMinutes: 1), 5 * 60)
        XCTAssertEqual(Schedule.interval(updateMinutes: 45), 45 * 60)
    }

    func testWaitsLongerAfterEachRefusal() {
        let waits = [1, 2, 3, 4, 5, 5000].map { Schedule.interval(updateMinutes: 5, refusals: $0) / 60 }
        XCTAssertEqual(waits, [5, 10, 20, 30, 30, 30])
        XCTAssertEqual(Schedule.interval(updateMinutes: 60, refusals: 4), 60 * 60)
    }

    func testSlowsDownWhileNobodyIsAtTheMac() {
        XCTAssertEqual(Schedule.interval(updateMinutes: 5, isIdle: true), 15 * 60)
        XCTAssertEqual(Schedule.interval(updateMinutes: 30, isIdle: true), 30 * 60)
    }

    func testDoesNotAskWithoutANetwork() {
        XCTAssertFalse(Schedule.asksByItself(isOnline: false, isScreenAsleep: false, hasAlerts: true))
    }

    func testDoesNotAskForASleepingScreenUnlessAlertsAreOn() {
        XCTAssertTrue(Schedule.asksByItself(isOnline: true, isScreenAsleep: false, hasAlerts: false))
        XCTAssertFalse(Schedule.asksByItself(isOnline: true, isScreenAsleep: true, hasAlerts: false))
        XCTAssertTrue(Schedule.asksByItself(isOnline: true, isScreenAsleep: true, hasAlerts: true))
    }

    func testNormalUpdatesAreNotStale() {
        for minutes in Schedule.choices {
            XCTAssertGreaterThan(Schedule.staleAfter(updateMinutes: minutes),
                                 Schedule.interval(updateMinutes: minutes, isIdle: true))
        }
    }
}
