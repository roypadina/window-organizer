import AppKit
import OSLog
import PadinaDesignSystem
import SwiftUI
import WindowOrganizerCore

/// Real windows from a menu-bar-only app (MBX-15): Dock icon and menu bar while one is open, back to
/// `.accessory` when the last one closes. Alert panels can't become main, so they don't count.
@MainActor
final class AccessoryWindows: NSObject, NSWindowDelegate {
    static let shared = AccessoryWindows()
    static let log = Logger(subsystem: "com.padina.window-organizer", category: "activation")

    func show(_ window: NSWindow) {
        window.delegate = self
        NSApp.setActivationPolicy(.regular)
        // Forceful: a user action, and on macOS 14+ the front app can refuse the activate() request (window opens behind).
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
        keepFront(window)
    }

    /// shortcut: ~0.5 s after the .accessory → .regular switch macOS hands activation back to the previous app (traced:
    /// Settings behind Ghostex, no click). Take it back once, within 1.5 s of the show, and only if there was no click or key
    /// press anywhere since (asked of the window server when activation goes, so no event monitor can lose the race: a click in
    /// Edge stole focus back, traced); drop when macOS stops. nil = Sparkle's update window.
    func keepFront(_ window: NSWindow?) {
        let shown = Date()
        var done = false
        let observer = NotificationCenter.default.addObserver(forName: NSApplication.didResignActiveNotification, object: nil, queue: .main) { _ in
            MainActor.assumeIsolated {
                let elapsed = Date().timeIntervalSince(shown)
                let input = [CGEventType.leftMouseDown, .rightMouseDown, .otherMouseDown, .keyDown]
                    .map { CGEventSource.secondsSinceLastEventType(.hidSystemState, eventType: $0) }.min() ?? 0
                guard !done, elapsed < 1.5, input > elapsed, NSApp.activationPolicy() == .regular, window?.isVisible ?? true else { return }
                done = true
                Self.log.notice("keepFront: took activation back from \(NSWorkspace.shared.frontmostApplication?.bundleIdentifier ?? "-", privacy: .public) \(Int(elapsed * 1000)) ms after showing \(window?.title ?? "the update window", privacy: .public)")
                NSApp.activate(ignoringOtherApps: true)
                window?.makeKeyAndOrderFront(nil)
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { NotificationCenter.default.removeObserver(observer) }
    }

    func windowWillClose(_ notification: Notification) {
        let closing = notification.object as? NSWindow
        let others = NSApp.windows.contains { $0 !== closing && $0.isVisible && $0.canBecomeMain }
        if !others { NSApp.setActivationPolicy(.accessory) }
    }
}

/// Own Settings window (MBX-16): `SettingsLink`/`openSettings` are unreliable in a menu-bar-only app.
@MainActor
final class SettingsWindow {
    static let shared = SettingsWindow()
    var controller: AppController?  // set once in WindowOrganizerApp.init
    private var window: NSWindow?

    func show() {
        guard let controller else { return }
        if window == nil {
            UsageData.count("settingsOpened")  // the window is released on close: once per open
            // A new autosave name: the old one kept the height of one short tab, too low for the sidebar window.
            let w = PDSettingsWindow.make(SettingsRoot(controller: controller), autosave: "SettingsSidebarWindow")
            window = w
            // Release the window on close: a kept-alive one keeps General's 2 s permission timer running.
            // Frame autosave and `settingsTab` restore the place and the page on the next open.
            Task { @MainActor [weak self] in
                for await _ in NotificationCenter.default.notifications(named: NSWindow.willCloseNotification, object: w) { break }
                self?.window = nil
            }
        }
        if let window { AccessoryWindows.shared.show(window) }
    }
}

/// The pages beside their sidebar; the open one is remembered for the next open (SET-3).
struct SettingsRoot: View {
    static let pageKey = "settingsTab"
    let controller: AppController
    @AppStorage(SettingsRoot.pageKey) private var page = "Shortcuts"
    @State private var appFilter = AppListFilter()  // held here so the search survives a look at another page

    var body: some View {
        PDSettings([
            PDSettingsPage("Shortcuts", symbol: "keyboard") { ShortcutsSettingsView(controller: controller) },
            PDSettingsPage("Behavior", symbol: "slider.horizontal.3") { BehaviorSettingsView(controller: controller) },
            PDSettingsPage("Apps", symbol: "macwindow.on.rectangle") { AppsSettingsView(controller: controller, filter: $appFilter) },
            PDSettingsPage("General", symbol: "gearshape") { GeneralSettingsView(controller: controller) },
        ], selection: $page)
        .appLook()
    }
}
