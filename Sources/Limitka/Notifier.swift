import AppKit
import LimitkaCore
import UserNotifications

/// Turns readings of the limits into macOS notifications.
@MainActor
final class Notifier: NSObject, ObservableObject, UNUserNotificationCenterDelegate {
    @Published var settings: AlertSettings {
        didSet {
            defaults.encode(settings, forKey: "alerts")
            if settings.isAnyOn && !oldValue.isAnyOn { requestPermission() }
        }
    }
    /// The user has turned notifications from Limitka off in macOS.
    @Published private(set) var isBlocked = false

    private let defaults = UserDefaults.standard
    private var tracker: AlertTracker {
        didSet { if tracker != oldValue { defaults.encode(tracker, forKey: "alertTracker") } }
    }
    /// Only an app bundle can notify; `swift run` has none.
    private let center = Bundle.main.bundleIdentifier == nil ? nil : UNUserNotificationCenter.current()

    override init() {
        settings = defaults.decode(AlertSettings.self, forKey: "alerts") ?? AlertSettings()
        tracker = defaults.decode(AlertTracker.self, forKey: "alertTracker") ?? AlertTracker()
        super.init()
        center?.delegate = self
    }

    func read(_ paces: [Pace], now: Date) {
        for pace in paces { send(tracker.read(pace, settings: settings, now: now), now: now) }
    }

    func checkResets(now: Date) {
        send(tracker.checkResets(settings: settings, now: now), now: now)
    }

    private func send(_ alerts: [Alert], now: Date) {
        for alert in alerts {
            let content = UNMutableNotificationContent()
            (content.title, content.body) = Strings.text(alert, now: now)
            content.sound = .default
            center?.add(UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil))
        }
    }

    // MARK: - Permission

    private func requestPermission() {
        Task {
            _ = try? await center?.requestAuthorization(options: [.alert, .sound])
            await refreshPermission()
        }
    }

    /// It can be changed in System Settings at any time.
    func refreshPermission() async {
        isBlocked = await center?.notificationSettings().authorizationStatus == .denied
    }

    func openSystemSettings() {
        let id = Bundle.main.bundleIdentifier ?? ""
        let pane = "x-apple.systempreferences:com.apple.Notifications-Settings.extension?id=\(id)"
        if let url = URL(string: pane) { NSWorkspace.shared.open(url) }
    }

    /// Without this, macOS shows nothing while the settings window is in front.
    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter, willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions { [.banner, .list, .sound] }
}
