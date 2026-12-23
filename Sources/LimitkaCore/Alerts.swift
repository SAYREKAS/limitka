import Foundation

/// What the user wants to be notified about. Everything is off until they turn it on.
public struct AlertSettings: Codable, Equatable, Sendable {
    /// The usage of one limit window passes one of these percentages.
    public struct Usage: Codable, Equatable, Sendable {
        public var isOn = false
        public var thresholds = [25, 50, 75, 100]

        /// The middle of the widest gap, as a round number where one fits.
        public var suggestedThreshold: Int? {
            let points = ([0, 100] + thresholds).sorted()
            let gaps = zip(points, points.dropFirst())
            guard let (low, high) = gaps.max(by: { $0.1 - $0.0 <= $1.1 - $1.0 }), high - low > 1
            else { return nil }
            let middle = (low + high) / 2, round = middle / 5 * 5
            return round > low ? round : middle
        }

        /// Puts the thresholds in order and removes doubles.
        public mutating func tidy() { thresholds = Set(thresholds).sorted() }
    }

    public var fiveHour = Usage()
    public var sevenDay = Usage()

    /// The usage is this many points ahead of an even pace.
    public var pace = false
    public var paceExcess = 10

    /// A limit has reset after at least this usage.
    public var reset = false
    public var resetMinimumUsage = 80

    /// This much of the week is unused with this many hours left.
    public var spare = false
    public var spareMinimum = 40
    public var spareHours = 24

    public init() {}

    public var isAnyOn: Bool { fiveHour.isOn || sevenDay.isOn || pace || reset || spare }

    func usage(_ kind: WindowKind) -> Usage { kind == .fiveHour ? fiveHour : sevenDay }
}

public enum Alert: Equatable, Sendable {
    case used(WindowKind, percent: Int, resetsAt: Date)
    case overPace(WindowKind, excess: Int, backAt: Date?)
    case reset(WindowKind)
    case spare(percent: Int, resetsAt: Date)
}

/// Remembers what has been seen of each limit window, so every alert comes once per
/// window, also when the app restarts in between.
public struct AlertTracker: Codable, Equatable, Sendable {
    private struct Window: Codable, Equatable {
        var resetsAt: Date
        var peak: Int
        var isOverPace = false
        var hasSpareAlert = false
        var hasEnded = false
    }

    private var windows: [WindowKind: Window] = [:]

    public init() {}

    /// Call this with every new reading, also while all alerts are off. Then turning an
    /// alert on doesn't report what happened long ago.
    public mutating func read(_ pace: Pace, settings: AlertSettings, now: Date) -> [Alert] {
        let kind = pace.kind
        var alerts: [Alert] = []
        guard var window = windows[kind] else {
            // The very first reading has nothing to be compared with.
            windows[kind] = Window(resetsAt: pace.resetsAt, peak: pace.usedPercent,
                                   isOverPace: pace.delta >= settings.paceExcess)
            return []
        }
        // The reported time can differ by a moment between readings of the same window.
        if abs(window.resetsAt.timeIntervalSince(pace.resetsAt)) > 600 {
            alerts += end(kind, settings: settings, now: now)
            window = Window(resetsAt: pace.resetsAt, peak: 0)
        }

        let usage = settings.usage(kind)
        if usage.isOn, usage.thresholds.contains(where: { window.peak < $0 && $0 <= pace.usedPercent }) {
            alerts.append(.used(kind, percent: pace.usedPercent, resetsAt: pace.resetsAt))
        }
        window.peak = max(window.peak, pace.usedPercent)

        if !window.isOverPace, pace.hasTarget, pace.delta >= settings.paceExcess {
            window.isOverPace = true
            if settings.pace, pace.usedPercent < 100 {
                alerts.append(.overPace(kind, excess: pace.delta, backAt: pace.backOnPaceAt))
            }
        } else if pace.delta <= 0 {
            window.isOverPace = false
        }

        let spare = 100 - pace.usedPercent
        if settings.spare, kind == .sevenDay, !window.hasSpareAlert, spare >= settings.spareMinimum,
           pace.resetsAt.timeIntervalSince(now) <= Double(settings.spareHours) * 3600 {
            window.hasSpareAlert = true
            alerts.append(.spare(percent: spare, resetsAt: pace.resetsAt))
        }

        window.resetsAt = pace.resetsAt
        windows[kind] = window
        return alerts
    }

    /// The end of a window is known in advance, so this needs no new reading.
    public mutating func checkResets(settings: AlertSettings, now: Date) -> [Alert] {
        WindowKind.allCases.flatMap { kind -> [Alert] in
            guard let window = windows[kind], window.resetsAt <= now else { return [] }
            return end(kind, settings: settings, now: now)
        }
    }

    private mutating func end(_ kind: WindowKind, settings: AlertSettings, now: Date) -> [Alert] {
        guard let window = windows[kind], !window.hasEnded else { return [] }
        windows[kind]?.hasEnded = true
        // After a long sleep of the Mac the news is too old.
        let isRecent = now.timeIntervalSince(window.resetsAt) < kind.duration
        return settings.reset && isRecent && window.peak >= settings.resetMinimumUsage ? [.reset(kind)] : []
    }
}
