import XCTest
@testable import LimitkaCore

final class PaceTests: XCTestCase {
    private let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/Kyiv")!
        return c
    }()

    private func date(_ s: String) -> Date {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = calendar.timeZone
        f.dateFormat = "yyyy-MM-dd HH:mm"
        return f.date(from: s)!
    }

    private func five(_ used: Double, leftMinutes: Double) -> Pace? {
        let now = date("2026-12-22 21:28")
        return Pace(kind: .fiveHour,
                    window: .init(usedPercent: used, resetsAt: now.addingTimeInterval(leftMinutes * 60)),
                    now: now)
    }

    /// The numbers of the reference screenshot: 35% (32%) +3% →3:23
    func testFiveHourOverPace() throws {
        let pace = try XCTUnwrap(five(35, leftMinutes: 203))
        XCTAssertEqual(pace.targetPercent, 32)
        XCTAssertEqual(pace.delta, 3)
        XCTAssertTrue(pace.isOver)
        let cells = pace.cells()
        XCTAssertEqual(cells.count, 60)
        XCTAssertEqual(cells.filter { $0 == .used }.count, 19)
        XCTAssertEqual(cells.filter { $0 == .over }.count, 2)
        XCTAssertEqual(cells[19], .over)
    }

    func testBackOnPaceIsWhenTargetReachesUsage() throws {
        let pace = try XCTUnwrap(five(35, leftMinutes: 203))
        // 35% of 300 minutes is minute 105; the window is at minute 97.
        XCTAssertEqual(try XCTUnwrap(pace.backOnPaceAt), date("2026-12-22 21:36"))
    }

    /// 35% (77%) −42%
    func testHeadroomCells() throws {
        let now = date("2026-12-22 12:00")
        let pace = try XCTUnwrap(Pace(
            kind: .sevenDay,
            window: .init(usedPercent: 35, resetsAt: now.addingTimeInterval(7 * 86400 * 0.225)),
            now: now))
        XCTAssertEqual(pace.targetPercent, 77)
        XCTAssertEqual(pace.delta, -42)
        XCTAssertNil(pace.backOnPaceAt)
        let cells = pace.cells()
        XCTAssertEqual(cells.filter { $0 == .used }.count, 20)
        XCTAssertEqual(cells.filter { $0 == .headroom }.count, 23)
        XCTAssertEqual(cells.filter { $0 == .empty }.count, 13)
    }

    func testWeeklyTargetStandsStillAtNight() throws {
        let window = LimitWindow(usedPercent: 50, resetsAt: date("2026-12-25 08:00"))
        func target(_ s: String) -> Int? {
            Pace(kind: .sevenDay, window: window, now: date(s),
                 activeHours: .standard, calendar: calendar)?.targetPercent
        }
        // Four full days of twelve hours out of seven.
        XCTAssertEqual(target("2026-12-21 22:00"), 57)
        XCTAssertEqual(target("2026-12-22 03:00"), 57)
        XCTAssertEqual(target("2026-12-22 10:00"), 57)
        XCTAssertEqual(target("2026-12-22 16:00"), 64)
    }

    /// The week runs from Thursday 17 to Thursday 24 December 2026; 19 and 20 are a weekend.
    func testWeeklyTargetStandsStillOnTheWeekend() {
        let window = LimitWindow(usedPercent: 50, resetsAt: date("2026-12-24 00:00"))
        func target(_ s: String, hours: ActiveHours) -> Int? {
            Pace(kind: .sevenDay, window: window, now: date(s), activeHours: hours,
                 skipsWeekends: true, calendar: calendar)?.targetPercent
        }
        for hours in [ActiveHours.wholeDay, .standard] {
            XCTAssertEqual(target("2026-12-19 00:00", hours: hours), 40)
            XCTAssertEqual(target("2026-12-20 15:00", hours: hours), 40)
            XCTAssertEqual(target("2026-12-21 00:00", hours: hours), 40)
            XCTAssertEqual(target("2026-12-22 00:00", hours: hours), 60)
        }
    }

    func testBackOnPaceSkipsTheWeekend() throws {
        // Friday evening, 50% used: the target gets there in the middle of Monday.
        let pace = try XCTUnwrap(Pace(
            kind: .sevenDay, window: .init(usedPercent: 50, resetsAt: date("2026-12-24 00:00")),
            now: date("2026-12-18 23:00"), skipsWeekends: true, calendar: calendar))
        XCTAssertEqual(pace.backOnPaceAt, date("2026-12-21 12:00"))
    }

    func testActiveHoursPastMidnight() {
        let spans = ActiveHours(startMinute: 20 * 60, endMinute: 2 * 60)
            .spans(from: date("2026-12-20 01:00"), to: date("2026-12-22 00:00"), calendar: calendar)
        // 01–02, then 20–02, then 20–00.
        XCTAssertEqual(spans.map { $0.duration / 3600 }, [1, 6, 4])
    }

    func testActiveHoursKeepLocalTimeAcrossDST() {
        // Kyiv leaves summer time on 25 October 2026.
        let spans = ActiveHours.standard
            .spans(from: date("2026-10-24 00:00"), to: date("2026-10-27 00:00"), calendar: calendar)
        XCTAssertEqual(spans.count, 3)
        for span in spans { XCTAssertEqual(calendar.component(.hour, from: span.start), 10) }
    }

    func testEndedWindowHasNoPace() {
        XCTAssertNil(five(80, leftMinutes: 0))
        XCTAssertNil(five(80, leftMinutes: -5))
    }

    func testYoungWindowIsNotPaintedRed() throws {
        let pace = try XCTUnwrap(five(4, leftMinutes: 296))
        XCTAssertFalse(pace.cells().contains(.over))
    }

    func testFullUsage() throws {
        let pace = try XCTUnwrap(five(100, leftMinutes: 60))
        XCTAssertEqual(pace.cells().filter { $0 == .over }.count, 12)
        XCTAssertNil(pace.backOnPaceAt)
    }
}
