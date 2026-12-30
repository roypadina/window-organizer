import PadinaDesignSystem
import ServiceManagement
import SwiftUI
import WindowOrganizerCore

/// First-launch welcome (MBX-18): why the app exists, how to use it, how to get back in without the icon (MBX-8),
/// the login item (MBX-17) and the Accessibility grant. Shown once from AppDelegate, again from Settings > General.
@MainActor
enum WelcomeWindow {
    private static var window: NSWindow?
    static var isShowing: Bool { window?.isVisible == true }  // the support card waits while it is up

    static func show() {
        guard let controller = SettingsWindow.shared.controller else { return }
        if window?.isVisible != true {  // rebuilt each time so the shortcut text is current
            let w = NSWindow(contentViewController: NSHostingController(rootView: WelcomeView(
                controller: controller,
                onDone: { window?.close() })))
            w.title = "Welcome"
            w.styleMask = [.titled, .closable]
            w.isReleasedWhenClosed = false
            w.center()
            window = w
            // Release the window on close so its view stops listening for app activation.
            Task { @MainActor in
                for await _ in NotificationCenter.default.notifications(named: NSWindow.willCloseNotification, object: w) { break }
                window = nil
            }
        }
        if let window {
            UsageData.holdUntilClosed(window)
            AccessoryWindows.shared.show(window)
        }
    }
}

struct WelcomeView: View {
    @ObservedObject var controller: AppController
    let onDone: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top, spacing: 12) {
                Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 56, height: 56).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 4) {
                    Text("Welcome to Window Organizer").font(PDType.sentence)
                    Text("Too many apps and windows open? Window Organizer clears them all at once: minimize, close, quit or force quit, from the menu bar or a keyboard shortcut.")
                        .foregroundStyle(AppLook.theme.secondaryInk).fixedSize(horizontal: false, vertical: true)
                }
            }
            row("menubar.rectangle", "Window Organizer lives in the menu bar.",
                "Click its icon to minimize all windows, close all windows, quit apps or force quit apps. Force Quit always asks first.")
            row("keyboard", "Or press a shortcut from any app.", shortcutsDetail)
            row("hand.raised", "Minimize and Close need Accessibility access.",
                "Quit and Force Quit work without it. Finder, menu bar apps and background processes are skipped by default; change that per app in Settings > Apps.")
            row("questionmark.circle", "Icon missing?",
                "The shortcuts still work. Open Window Organizer again from Applications to get Settings, or check System Settings > Menu Bar.")
            // Their own height: a window sized to its content would otherwise squeeze the cards and cut their words.
            PDGroup { LaunchAtLoginToggle() }.fixedSize(horizontal: false, vertical: true)
            UsageDataWelcomeToggle()
            SupportBox().fixedSize(horizontal: false, vertical: true)
            HStack {
                if !controller.isAccessibilityGranted {
                    // Prompt + System Settings > Privacy & Security > Accessibility.
                    Button("Allow Accessibility…") { controller.grantAccessibility() }
                        .pdButton(tip: "Opens System Settings > Privacy & Security")
                }
                Spacer()
                Button("Done", action: onDone).keyboardShortcut(.defaultAction).pdButton(.filled, tip: "Close (↩)")
            }
        }
        .padding(24)
        .frame(width: 480)
        .foregroundStyle(AppLook.theme.ink)
        .background(AppLook.theme.window)
        .appLook()
        .onAppear { controller.refreshPermissions() }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            controller.refreshPermissions()  // the user may have granted it in System Settings
        }
    }

    /// The live shortcuts, so a rebound key is never described wrong.
    private var shortcutsDetail: String {
        let keys = OrganizerAction.allCases.compactMap { action in
            controller.preferences.shortcuts[action].map { "\(shortName(action)) \($0.displayString)" }
        }
        return (keys.isEmpty ? "No shortcuts are set." : keys.joined(separator: ", ") + ".") + " Change them in Settings > Shortcuts."
    }

    private func shortName(_ action: OrganizerAction) -> String {
        switch action {
        case .minimizeAllWindows: "Minimize"
        case .closeAllWindows: "Close"
        case .quitApps: "Quit"
        case .forceQuitApps: "Force Quit"
        }
    }

    private func row(_ symbol: String, _ title: String, _ detail: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            PDCircle(.news, icon: PDIcon(symbol))
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(PDType.title)
                Text(detail).foregroundStyle(AppLook.theme.secondaryInk).fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

/// Settings > General and the welcome window (MBX-17): user action only, status re-read on activation.
struct LaunchAtLoginToggle: View {
    @State private var status = SMAppService.mainApp.status

    var body: some View {
        Group {
            PDToggle("Open at Login", caption: status == .notFound ? "Move Window Organizer to Applications to open it at login." : "", isOn: Binding(
                get: { status == .enabled },
                set: { on in
                    try? on ? SMAppService.mainApp.register() : SMAppService.mainApp.unregister()
                    status = SMAppService.mainApp.status
                }))
            if status == .requiresApproval {
                PDBlock {
                    Button("Allow in Login Items…") { SMAppService.openSystemSettingsLoginItems() }
                        .pdButton(small: true, tip: "Opens System Settings, where macOS asks for your OK")
                }
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            status = SMAppService.mainApp.status  // the user may change it in System Settings
        }
    }
}

/// Quiet Ko-fi box (house style H1): the app's own next step stays the primary button, so this one is not filled.
struct SupportBox: View {
    var body: some View {
        PDGroup {
            PDLine("Free and open source", caption: "If Window Organizer saves you time, a coffee on Ko-fi keeps the next one coming.", strong: true) {
                Link("Support on Ko-fi ☕", destination: WindowOrganizerApp.koFiURL)
                    .pdButton(tip: "Open ko-fi.com in the browser")
            }
        }
    }
}

/// The switch with one short line, for the Welcome window.
@MainActor
struct UsageDataWelcomeToggle: View {
    @State private var on = UsageData.enabled

    var body: some View {
        if !UsageData.endpoint().isEmpty {
            PDGroup {
                PDToggle("Share anonymous usage data",
                         caption: "Once a day, with a random ID: app and macOS versions, settings, use counts and which of my other apps are installed. Change it later in Settings › General › Usage Data.",
                         isOn: Binding(get: { on }, set: {
                             on = $0
                             UsageData.enabled = $0
                         }))
            }
            .fixedSize(horizontal: false, vertical: true)
        }
    }
}
