import Foundation

/// When to ask for the limits again. Anthropic limits how often they can be read and
/// doesn't publish the number, so Limitka asks rarely and slows down by itself.
public enum Schedule {
    /// Minutes between updates that the settings offer.
    public static let choices = [5, 10, 15, 20, 30, 45, 60]
    /// Opening the menu asks no more often than this.
    public static let shortestInterval: TimeInterval = 2 * 60
    /// The first wait after a refusal. Opening the menu respects it too.
    public static let firstRetry: TimeInterval = 5 * 60

    /// - Parameters:
    ///   - refusals: how many times in a row no limits have come: 5, 10, 20, then 30 minutes.
    ///   - isIdle: nobody is using the Mac.
    public static func interval(updateMinutes: Int, refusals: Int = 0, isIdle: Bool = false) -> TimeInterval {
        let chosen = TimeInterval(max(updateMinutes, choices[0]) * 60)
        let retry = refusals > 0 ? min(firstRetry * pow(2, Double(refusals - 1)), 30 * 60) : 0
        return max(chosen, retry, isIdle ? 15 * 60 : 0)
    }

    /// Whether to ask without the user. There is no point without a network, or while the
    /// screen sleeps and no notification waits for the numbers.
    public static func asksByItself(isOnline: Bool, isScreenAsleep: Bool, hasAlerts: Bool) -> Bool {
        isOnline && (!isScreenAsleep || hasAlerts)
    }

    /// From this age on, the numbers are shown with their time.
    public static func staleAfter(updateMinutes: Int) -> TimeInterval {
        max(20 * 60, 2 * interval(updateMinutes: updateMinutes))
    }
}
