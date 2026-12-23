import AppKit
import Combine
import LimitkaCore
import SwiftUI

/// The status item opens a real menu, like the system's own menu bar items. macOS
/// draws its background and keeps it attached to the menu bar. The main window makes
/// Limitka a regular app, with a Dock icon and menus, for as long as it is open.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate, NSWindowDelegate {
    private let model = Model()
    private lazy var statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private lazy var limitsView = makeLimitsView()
    private lazy var mainWindow = makeMainWindow()
    private var subscription: AnyCancellable?
    private var statusContent: StatusContent?

    /// Everything the status item shows. It is only redrawn when this changes.
    private struct StatusContent: Equatable {
        let paces: [Pace?]
        let labelled: Pace?
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.mainMenu = makeMainMenu()

        statusItem.button?.imagePosition = .imageLeading
        statusItem.button?.setAccessibilityLabel("Limitka")
        statusItem.menu = makeStatusMenu()

        // objectWillChange fires before the change, so the update waits for the next turn.
        subscription = model.objectWillChange
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in MainActor.assumeIsolated { self?.updateStatusItem() } }
        updateStatusItem()

        if !UserDefaults.standard.bool(forKey: "openedBefore") {
            UserDefaults.standard.set(true, forKey: "openedBefore")
            showMainWindow()
        }
    }

    /// Opening the app again, for example from Finder, shows its window.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        showMainWindow()
        return false
    }

    private func updateStatusItem() {
        let content = StatusContent(paces: WindowKind.allCases.map(model.pace),
                                    labelled: model.menuBarText.flatMap(model.pace))
        guard content != statusContent, let button = statusItem.button else { return }
        statusContent = content

        button.image = MenuBarIcon.image(content.paces)
        let color: NSColor = switch content.labelled?.delta ?? 0 {
        case 1...: .systemRed
        case ..<0: .systemGreen
        default: .labelColor
        }
        button.attributedTitle = NSAttributedString(
            string: content.labelled.map { " " + Strings.delta($0.delta) } ?? "",
            attributes: [
                .font: NSFont.monospacedDigitSystemFont(ofSize: NSFont.systemFontSize, weight: .regular),
                .foregroundColor: color,
            ])
    }

    // MARK: - Menus

    private func makeStatusMenu() -> NSMenu {
        let limits = NSMenuItem()
        limits.view = limitsView

        // The buttons in the view do the work. These keep the usual shortcuts.
        let settings = NSMenuItem(title: Strings.openSettings, action: #selector(showMainWindow),
                                  keyEquivalent: ",")
        settings.target = self
        let shortcuts = [settings, makeQuitItem()]
        for item in shortcuts {
            item.isHidden = true
            item.allowsKeyEquivalentWhenHidden = true
        }

        let menu = NSMenu()
        menu.items = [limits] + shortcuts
        menu.delegate = self
        return menu
    }

    private func makeLimitsView() -> NSHostingView<LimitsView> {
        NSHostingView(rootView: LimitsView(
            model: model,
            openSettings: { [weak self] in self?.closeMenu { self?.showMainWindow() } },
            quit: { [weak self] in self?.closeMenu { NSApp.terminate(nil) } }))
    }

    /// The action waits until the menu has closed.
    private func closeMenu(then action: @escaping @MainActor () -> Void) {
        statusItem.menu?.cancelTracking()
        DispatchQueue.main.async { action() }
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        model.refresh()
        limitsView.layoutSubtreeIfNeeded()
        limitsView.setFrameSize(limitsView.fittingSize)
    }

    private func makeMainMenu() -> NSMenu {
        let app = NSMenu()
        app.items = [
            NSMenuItem(title: Strings.about,
                       action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)), keyEquivalent: ""),
            .separator(),
            makeQuitItem(),
        ]
        let window = NSMenu(title: Strings.windowMenu)
        window.items = [
            NSMenuItem(title: Strings.closeWindow, action: #selector(NSWindow.performClose),
                       keyEquivalent: "w"),
            NSMenuItem(title: Strings.minimize, action: #selector(NSWindow.performMiniaturize),
                       keyEquivalent: "m"),
        ]
        let main = NSMenu()
        main.items = [app, window].map { submenu in
            let item = NSMenuItem()
            item.submenu = submenu
            return item
        }
        return main
    }

    private func makeQuitItem() -> NSMenuItem {
        NSMenuItem(title: Strings.quit, action: #selector(NSApplication.terminate), keyEquivalent: "q")
    }

    // MARK: - Main window

    private func makeMainWindow() -> NSWindow {
        let window = NSWindow(contentViewController: NSHostingController(rootView: SettingsView(model: model)))
        window.title = "Limitka"
        window.styleMask = [.titled, .closable, .miniaturizable]
        window.isReleasedWhenClosed = false
        window.delegate = self
        center(window)
        return window
    }

    /// `NSWindow.center()` puts a window above the middle, and SwiftUI may not have given
    /// this one its final size yet. So the size is set first, and then the exact middle.
    private func center(_ window: NSWindow) {
        guard let content = window.contentView, let screen = NSScreen.main else { return }
        content.layoutSubtreeIfNeeded()
        window.setContentSize(content.fittingSize)
        let area = screen.visibleFrame, size = window.frame.size
        window.setFrameOrigin(NSPoint(x: (area.midX - size.width / 2).rounded(),
                                      y: (area.midY - size.height / 2).rounded()))
    }

    @objc private func showMainWindow() {
        model.refresh()
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
        mainWindow.makeKeyAndOrderFront(nil)
    }

    func windowDidBecomeKey(_ notification: Notification) {
        model.refreshLaunchAtLogin()
    }

    func windowWillClose(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
    }
}
