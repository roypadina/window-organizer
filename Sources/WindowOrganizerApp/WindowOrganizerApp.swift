import SwiftUI
import WindowOrganizerCore

@main
struct WindowOrganizerApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    // Plain let, not @StateObject: the Settings window needs the same controller, and it is built once here.
    private let controller: AppController

    init() {
        let controller = AppController()
        self.controller = controller
        SettingsWindow.shared.controller = controller
        UsageData.endpoint = { FeedbackWindow.app.endpoint }  // Welcome can be built before the setup task runs.
        Task { @MainActor in
            FeedbackWindow.app = FeedbackApp(
                name: "Window Organizer", slug: "windoworganizer", repo: "roypadina/window-organizer",
                diagnostics: {
                    ["Accessibility: \(controller.isAccessibilityGranted ? "granted" : "not granted")",
                     "Scope: \(controller.preferences.scope.title)"]
                },
                present: { AccessoryWindows.shared.show($0) },
                supporterNote: "Tipped on Ko-fi? Add your Ko-fi name and your request goes to the front of my queue.",
                onBugSent: { controller.recordBugSent() })
            UsageData.slug = "windoworganizer"
            if ProcessInfo.processInfo.environment["WINDOW_ORGANIZER_TEST"] == "1" { UsageData.blocked = true }
            UsageData.start()
            controller.startUsageReports()
        }
    }

    var body: some Scene {
        MenuBarExtra {
            MenuContent(controller: controller)
        } label: {
            Image(nsImage: Self.menuBarIcon)
                .accessibilityLabel("Window Organizer")
        }
        .commands {  // App menu while a window is open (policy .regular)
            CommandGroup(replacing: .appSettings) {
                Button("Settings…") { SettingsWindow.shared.show() }.keyboardShortcut(",")
            }
        }
    }
}

private struct MenuContent: View {
    @ObservedObject var controller: AppController
    @ObservedObject private var updateNotice = Updates.notice

    var body: some View {
        // Minimize and Close do nothing without Accessibility, so say so here instead of only in Settings (FLW-9).
        if !controller.isAccessibilityGranted {
            Button("Grant Accessibility Access…") {
                controller.grantAccessibility()
            }

            Divider()
        }

        if controller.supportPromptShowing {  // the receipt card is mouse-only; same three answers here
            Section("Support Window Organizer") {
                Button("Tip a Coffee on Ko-fi ☕") { SupportPanel.respond(.support); SupportPanel.close() }
                Button("Ask Me in 2 Weeks") { SupportPanel.respond(.snooze); SupportPanel.close() }
                Button("Don't Ask Again") { SupportPanel.respond(.never); SupportPanel.close() }
            }

            Divider()
        }

        if controller.feedbackCardShowing {  // the feedback card is mouse-only; same four answers here
            Section("Feedback for Window Organizer") {
                Button("Report a Bug…") { FeedbackCardPanel.answer(.report(.bug)) }
                Button("Request a Feature…") { FeedbackCardPanel.answer(.report(.feature)) }
                Button("Not Now") { FeedbackCardPanel.answer(.notNow) }
                Button("Don't Ask Again") { FeedbackCardPanel.answer(.never) }
            }

            Divider()
        }

        actionButton(.minimizeAllWindows)
        actionButton(.closeAllWindows)
        actionButton(.quitApps)

        Divider()

        Button("Force Quit Apps…") {
            controller.perform(.forceQuitApps)
        }

        Divider()

        Button(Updates.menuTitle) { Updates.check() }.disabled(!updateNotice.canCheck)

        Button("Settings…") { SettingsWindow.shared.show() }.keyboardShortcut(",")

        Divider()

        if #available(macOS 15, *) {  // hold ⌥: preview the feedback card without recording an ask
            Button(FeedbackKind.bug.menuTitle) { FeedbackWindow.show(.bug) }
                .modifierKeyAlternate(.option) {
                    Button("Show Feedback Prompt Now") { controller.presentFeedbackCard(record: false) }
                }
        } else {
            Button(FeedbackKind.bug.menuTitle) { FeedbackWindow.show(.bug) }
        }
        Button(FeedbackKind.feature.menuTitle) { FeedbackWindow.show(.feature) }

        Divider()

        Button("About Window Organizer") {
            AboutWindow.show()
        }

        if #available(macOS 15, *) {  // hold ⌥: preview the support card without recording an ask
            Button("Support on Ko-fi ☕") {
                NSWorkspace.shared.open(WindowOrganizerApp.koFiURL)
            }
            .modifierKeyAlternate(.option) {
                Button("Show Support Prompt Now") { controller.presentSupportPrompt(record: false) }
            }
        } else {
            Button("Support on Ko-fi ☕") {
                NSWorkspace.shared.open(WindowOrganizerApp.koFiURL)
            }
        }

        Button("Quit Window Organizer") {
            NSApplication.shared.terminate(nil)
        }
        .keyboardShortcut("q")
    }

    private func actionButton(_ action: OrganizerAction) -> some View {
        Button(action.title) {
            controller.perform(action)
        }
        .keyboardShortcut(controller.preferences.shortcuts[action]?.menuShortcut)
    }
}

private extension OrganizerShortcut {
    /// Shows the recorded global shortcut in the menu (KBD-1). Display only: the Carbon hot key consumes the
    /// keystroke first, so the item can't double-fire. Letters and digits only; other keys have no safe key equivalent.
    var menuShortcut: KeyboardShortcut? {
        guard let keyCode, Self.specialKeyLabels[keyCode] == nil, key.count == 1,
              let character = key.lowercased().first, character.isLetter || character.isNumber else { return nil }
        var modifiers: EventModifiers = []
        if self.modifiers.contains(.command) { modifiers.insert(.command) }
        if self.modifiers.contains(.option) { modifiers.insert(.option) }
        if self.modifiers.contains(.control) { modifiers.insert(.control) }
        if self.modifiers.contains(.shift) { modifiers.insert(.shift) }
        return KeyboardShortcut(KeyEquivalent(character), modifiers: modifiers)
    }
}

extension WindowOrganizerApp {
    static let koFiURL = URL(string: "https://ko-fi.com/roypadina")!

    /// Template image bundled by Scripts/package_app.sh; `swift run` has no bundle resources, so it falls back to an SF Symbol.
    static let menuBarIcon: NSImage = {
        let image = NSImage(named: "menubar")
            ?? NSImage(systemSymbolName: "rectangle.3.group", accessibilityDescription: nil)
            ?? NSImage()
        image.isTemplate = true
        image.accessibilityDescription = "Window Organizer"
        return image
    }()
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    @MainActor func applicationDidFinishLaunching(_ notification: Notification) {
        NSApplication.shared.setActivationPolicy(.accessory)
        // Ko-fi card: its first-ask clock starts at the first launch of the version that ships it.
        if UserDefaults.standard.object(forKey: AppController.supportInstallDateKey) == nil {
            UserDefaults.standard.set(Date(), forKey: AppController.supportInstallDateKey)
        }
        // Sparkle asks on the second launch before any check; never in test runs or a bare `swift run`.
        if ProcessInfo.processInfo.environment["WINDOW_ORGANIZER_TEST"] != "1", Bundle.main.bundleIdentifier != nil {
            _ = Updates.controller
        }
        // First launch only (MBX-18); never in the headless test pipeline.
        guard ProcessInfo.processInfo.environment["WINDOW_ORGANIZER_TEST"] != "1",
              !UserDefaults.standard.bool(forKey: "didShowWelcome") else { return }
        UserDefaults.standard.set(true, forKey: "didShowWelcome")
        WelcomeWindow.show()
    }

    /// Opening Window Organizer again (Finder, Raycast) shows Settings: the way in when the icon is hidden (MBX-8).
    @MainActor func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag { SettingsWindow.shared.show() }
        return true
    }
}
