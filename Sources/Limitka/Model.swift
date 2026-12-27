import AppKit
import LimitkaCore
import Network
import ServiceManagement
import SwiftUI

@MainActor
final class Model: ObservableObject {
    @Published private(set) var limits = Limits()
    @Published private(set) var updatedAt: Date?
    @Published private(set) var failure: ClaudeCode.Failure?
    @Published private(set) var isUpdating = false
    @Published private(set) var now = Date()
    @Published private(set) var launchAtLogin = false

    /// The window whose difference from the pace stands next to the icon.
    @AppStorage("menuBarText") var menuBarText: WindowKind?
    @AppStorage("usesActiveHours") var usesActiveHours = true
    @AppStorage("skipsWeekends") var skipsWeekends = false
    @AppStorage("updateMinutes") var updateMinutes = 5
    @Published var activeHours: ActiveHours {
        didSet { defaults.encode(activeHours, forKey: "activeHours") }
    }

    let notifier = Notifier()
    private let defaults = UserDefaults.standard
    private var lastAttempt = Date.distantPast
    /// How many updates in a row have brought no limits.
    private var failures = 0
    private let network = NWPathMonitor()
    private var isOnline = true

    private var updateInterval: TimeInterval {
        // kCGAnyInputEventType, which has no name in Swift.
        let idle = CGEventSource.secondsSinceLastEventType(
            .combinedSessionState, eventType: CGEventType(rawValue: ~0)!)
        return Schedule.interval(updateMinutes: updateMinutes,
                                 refusals: failure == .unavailable ? failures : 0,
                                 isIdle: idle > 5 * 60)
    }

    init() {
        activeHours = defaults.decode(ActiveHours.self, forKey: "activeHours") ?? .standard
        limits = defaults.decode(Limits.self, forKey: "limits") ?? Limits()
        updatedAt = defaults.object(forKey: "updatedAt") as? Date

        updateMinutes = max(updateMinutes, Schedule.choices[0])

        network.pathUpdateHandler = { @Sendable [weak self] path in
            let isOnline = path.status != .unsatisfied
            Task { @MainActor in self?.networkChanged(isOnline: isOnline) }
        }
        network.start(queue: .global(qos: .utility))

        // The model lives as long as the app, so nothing has to stop these loops.
        Task {
            // Without a network the limits look refused, so the wait starts over after sleep.
            for await _ in NSWorkspace.shared.notificationCenter
                .notifications(named: NSWorkspace.didWakeNotification).map({ _ in () }) {
                failures = min(failures, 1)
            }
        }
        Task {
            // New numbers as soon as somebody can see them again.
            for await _ in NSWorkspace.shared.notificationCenter
                .notifications(named: NSWorkspace.screensDidWakeNotification).map({ _ in () }) {
                refresh()
            }
        }
        Task {
            while true {
                tick()
                try? await Task.sleep(for: .seconds(60), tolerance: .seconds(6))
            }
        }
    }

    private func tick() {
        now = Date()
        notifier.checkResets(now: now)
        updateIfDue()
    }

    private func updateIfDue() {
        guard Schedule.asksByItself(isOnline: isOnline,
                                    isScreenAsleep: CGDisplayIsAsleep(CGMainDisplayID()) != 0,
                                    hasAlerts: notifier.settings.isAnyOn) else { return }
        update(ifOlderThan: updateInterval)
    }

    private func networkChanged(isOnline: Bool) {
        guard isOnline != self.isOnline else { return }
        self.isOnline = isOnline
        guard isOnline else { return }
        // What failed without a network says nothing about the next try.
        failures = min(failures, 1)
        updateIfDue()
    }

    /// Called when the menu or the window opens.
    func refresh() {
        now = Date()
        guard isOnline else { return }
        update(ifOlderThan: failure == .unavailable ? Schedule.firstRetry : Schedule.shortestInterval)
    }

    /// The Update button. It also skips the wait.
    func updateNow() {
        // Clicks must not make the automatic updates wait longer.
        failures = max(failures - 1, 0)
        update(ifOlderThan: 0)
    }

    private func update(ifOlderThan age: TimeInterval) {
        guard !isUpdating, Date().timeIntervalSince(lastAttempt) >= age else { return }
        lastAttempt = Date()
        guard let claude = ClaudeCode.find(chosenPath: defaults.string(forKey: "claudePath")) else {
            failure = .notFound
            return
        }
        isUpdating = true
        Task {
            do {
                limits = try await claude.limits()
                updatedAt = Date()
                failure = nil
                failures = 0
                defaults.encode(limits, forKey: "limits")
                defaults.set(updatedAt, forKey: "updatedAt")
                now = Date()
                notifier.read(WindowKind.allCases.compactMap(pace), now: now)
            } catch {
                failure = error as? ClaudeCode.Failure ?? .failed(error.localizedDescription)
                failures += 1
            }
            now = Date()
            isUpdating = false
        }
    }

    /// Nil while there is no running window or no data at all.
    func pace(_ kind: WindowKind) -> Pace? {
        limits[kind].flatMap {
            Pace(kind: kind, window: $0, now: now,
                 activeHours: usesActiveHours ? activeHours : .wholeDay, skipsWeekends: skipsWeekends)
        }
    }

    /// The failure, if the user has to do something about it. Limitka gets over the others
    /// by itself and keeps showing the last numbers.
    var problem: ClaudeCode.Failure? {
        switch failure {
        case .notFound: .notFound
        // One bad answer is not a sign-out if it has worked before.
        case .noLimits where updatedAt == nil || failures >= 3: .noLimits
        // An account without plan limits never gets any.
        case .unavailable where updatedAt == nil && failures >= 3: .noLimits
        case .failed where updatedAt == nil && failures >= 3: failure
        default: nil
        }
    }

    /// The time of the numbers, once they are older than usual.
    var staleSince: Date? {
        updatedAt.flatMap {
            now.timeIntervalSince($0) < Schedule.staleAfter(updateMinutes: updateMinutes) ? nil : $0
        }
    }

    /// The line under a bar.
    func hint(_ kind: WindowKind) -> String {
        if let problem { return Strings.short(problem) }
        if updatedAt == nil { return Strings.updating }
        guard let pace = pace(kind) else {
            return limits[kind].map { Strings.wasReset(at: Strings.time($0.resetsAt, now: now)) }
                ?? Strings.noWindow
        }
        let advice = if pace.usedPercent >= 100 {
            Strings.exhausted
        } else if let date = pace.backOnPaceAt {
            Strings.over(backAt: Strings.time(date, now: now))
        } else {
            pace.delta == 0 ? Strings.onPace : Strings.headroom(-pace.delta)
        }
        return staleSince.map { advice + " · " + Strings.asOf(Strings.time($0, now: now)) } ?? advice
    }

    func chooseClaude() {
        let panel = NSOpenPanel()
        panel.message = Strings.chooseMessage
        panel.showsHiddenFiles = true
        guard panel.runModal() == .OK, let url = panel.url else { return }
        defaults.set(url.path, forKey: "claudePath")
        updateNow()
    }

    func setLaunchAtLogin(_ on: Bool) {
        // The errors only say "Operation not permitted", so the result tells what happened.
        if on { try? SMAppService.mainApp.register() } else { try? SMAppService.mainApp.unregister() }
        refreshLaunchAtLogin()
        guard launchAtLogin != on else { return }

        let alert = NSAlert()
        alert.messageText = Strings.loginItemRefused(on: on)
        alert.informativeText = SMAppService.mainApp.status == .requiresApproval
            ? Strings.loginItemNeedsApproval : on ? Strings.loginItemIsOld : Strings.loginItemStays
        alert.addButton(withTitle: Strings.openLoginItems)
        alert.addButton(withTitle: Strings.cancel)
        if alert.runModal() == .alertFirstButtonReturn { SMAppService.openSystemSettingsLoginItems() }
    }

    /// It can also be changed in System Settings.
    func refreshLaunchAtLogin() { launchAtLogin = SMAppService.mainApp.status == .enabled }
}

extension UserDefaults {
    func encode(_ value: some Encodable, forKey key: String) {
        set(try? JSONEncoder().encode(value), forKey: key)
    }

    func decode<T: Decodable>(_ type: T.Type, forKey key: String) -> T? {
        data(forKey: key).flatMap { try? JSONDecoder().decode(type, from: $0) }
    }
}
