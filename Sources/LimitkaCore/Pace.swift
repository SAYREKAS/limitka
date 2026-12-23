import Foundation

public enum CellStyle: Equatable, Sendable {
    /// Used, within the pace.
    case used
    /// Used beyond the pace.
    case over
    /// Not used yet, although the pace allows it.
    case headroom
    /// Still ahead.
    case empty
}

public struct Pace: Equatable, Sendable {
    public let kind: WindowKind
    public let usedPercent: Int
    /// What an even burn would have used by now.
    public let targetPercent: Int
    public let resetsAt: Date
    /// When the target catches up with the usage, if usage is ahead of it.
    public let backOnPaceAt: Date?

    /// Positive: over pace. Negative: headroom.
    public var delta: Int { usedPercent - targetPercent }
    public var isOver: Bool { delta > 0 }
    /// In the first minutes of a window the target is too small to compare with.
    var hasTarget: Bool { targetPercent >= 3 }

    /// Nil once the window has ended: the last reading no longer applies.
    public init?(kind: WindowKind, window: LimitWindow, now: Date,
                 activeHours: ActiveHours = .wholeDay, skipsWeekends: Bool = false,
                 calendar: Calendar = .current) {
        guard window.resetsAt > now else { return nil }
        self.kind = kind
        resetsAt = window.resetsAt
        usedPercent = Int(min(max(window.usedPercent, 0), 100).rounded())

        let start = window.resetsAt.addingTimeInterval(-kind.duration)
        var spans: [DateInterval] = []
        if kind == .sevenDay {
            spans = activeHours.spans(from: start, to: window.resetsAt,
                                      skipsWeekends: skipsWeekends, calendar: calendar)
        }
        if spans.isEmpty { spans = [DateInterval(start: start, end: window.resetsAt)] }

        let total = spans.reduce(0) { $0 + $1.duration }
        let elapsed = spans.reduce(0) { sum, span in
            sum + min(max(now.timeIntervalSince(span.start), 0), span.duration)
        }
        targetPercent = Int((elapsed / total * 100 + 1e-9).rounded(.down))

        let isAhead = usedPercent > targetPercent && usedPercent < 100
        backOnPaceAt = isAhead ? Pace.date(after: total * Double(usedPercent) / 100, in: spans) : nil
    }

    /// The moment when this much active time has passed.
    private static func date(after activeTime: TimeInterval, in spans: [DateInterval]) -> Date? {
        var left = activeTime
        for span in spans {
            if left <= span.duration { return span.start.addingTimeInterval(left) }
            left -= span.duration
        }
        return nil
    }

    public func cells(count: Int? = nil) -> [CellStyle] {
        let count = count ?? kind.cells
        let used = Pace.filled(usedPercent, of: count)
        let target = hasTarget ? Pace.filled(targetPercent, of: count) : used
        return (0..<count).map { i in
            if i < min(used, target) { return .used }
            if i < used { return .over }
            if i < target { return .headroom }
            return .empty
        }
    }

    private static func filled(_ percent: Int, of count: Int) -> Int {
        guard percent > 0 else { return 0 }
        return min(max((percent * count + 50) / 100, 1), count)
    }
}
