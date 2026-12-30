import AppKit
import PadinaDesignSystem
import SwiftUI
import WindowOrganizerCore
import XCTest
@testable import WindowOrganizerApp

private final class MemoryStore: PreferencesPersisting {
    var value = OrganizerPreferences.defaults
    func load() -> OrganizerPreferences { value }
    func save(_ preferences: OrganizerPreferences) { value = preferences }
}

private struct FakePermissions: PermissionsHelping {
    var isAccessibilityTrusted: Bool { true }
    func openAccessibilitySettings() {}
    func requestAccessibilityPermissionPrompt() {}
}

/// Dev-only: renders README screenshots offscreen. Skipped unless RENDER_SCREENSHOTS=<output dir>.
/// Usage: RENDER_SCREENSHOTS=$PWD/docs/screenshots swift test --filter ScreenshotRenderTests
@MainActor
final class ScreenshotRenderTests: XCTestCase {
    // Give native switches their active appearance in the offscreen Welcome render.
    private final class FrontWindow: NSWindow {
        override var isKeyWindow: Bool { true }
        override var isMainWindow: Bool { true }
        override var canBecomeKey: Bool { true }
        @objc func _hasActiveAppearance() -> Bool { true }
        @objc func _hasKeyAppearance() -> Bool { true }
        @objc func _hasMainAppearance() -> Bool { true }
        @objc func hasKeyAppearance() -> Bool { true }
        @objc func hasMainAppearance() -> Bool { true }
    }

    private func render<V: View>(_ view: V, name: String, dir: String, dark: Bool = false, active: Bool = false) throws {
        let host = NSHostingView(rootView: view.environment(\.controlActiveState, .key))
        let size = host.fittingSize
        host.frame = NSRect(origin: .zero, size: size)
        let win = active
            ? FrontWindow(contentRect: host.frame, styleMask: [.titled], backing: .buffered, defer: false)
            : NSWindow(contentRect: host.frame, styleMask: [.titled], backing: .buffered, defer: false)
        win.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
        win.contentView = host
        host.layoutSubtreeIfNeeded()
        RunLoop.main.run(until: Date().addingTimeInterval(0.5))
        try write(host, name: name, dir: dir)
    }

    private func write(_ view: NSView, name: String, dir: String) throws {
        view.layoutSubtreeIfNeeded()
        let size = view.bounds.size, scale = 2
        let rep = try XCTUnwrap(NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: Int(size.width) * scale, pixelsHigh: Int(size.height) * scale,
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0))
        rep.size = size
        view.cacheDisplay(in: view.bounds, to: rep)
        let png = try XCTUnwrap(rep.representation(using: .png, properties: [:]))
        try png.write(to: URL(fileURLWithPath: dir).appendingPathComponent(name))
    }

    func test_renderScreenshots() throws {
        guard let dir = ProcessInfo.processInfo.environment["RENDER_SCREENSHOTS"] else {
            throw XCTSkip("set RENDER_SCREENSHOTS=<dir> to render")
        }
        let controller = AppController(
            preferencesStore: MemoryStore(),
            permissionsHelper: FakePermissions(),
            registersShortcuts: false
        )
        UserDefaults.standard.set("Shortcuts", forKey: SettingsRoot.pageKey)
        // The whole window, sidebar and title bar buttons too; never shown.
        let window = PDSettingsWindow.make(SettingsRoot(controller: controller).environment(\.controlActiveState, .key), height: 480)
        window.appearance = NSAppearance(named: .aqua)
        RunLoop.main.run(until: Date().addingTimeInterval(0.8))
        try write(XCTUnwrap(window.contentView?.superview), name: "settings-shortcuts.png", dir: dir)
    }

    func test_renderWelcome() throws {
        guard let dir = ProcessInfo.processInfo.environment["RENDER_WELCOME"] else {
            throw XCTSkip("set RENDER_WELCOME=<dir> to render")
        }
        let controller = AppController(preferencesStore: MemoryStore(), permissionsHelper: FakePermissions(), registersShortcuts: false)
        let endpoint = UsageData.endpoint
        UsageData.endpoint = { "http://127.0.0.1:8787" }
        defer { UsageData.endpoint = endpoint }
        for dark in [false, true] {
            try render(WelcomeView(controller: controller, onDone: {}),
                       name: dark ? "welcome-dark.png" : "welcome.png", dir: dir, dark: dark, active: true)
        }
    }

    /// Review renders of the feedback card and form: `RENDER_FEEDBACK=<dir> swift test --filter ScreenshotRenderTests`.
    func test_renderFeedback() throws {
        guard let dir = ProcessInfo.processInfo.environment["RENDER_FEEDBACK"] else { throw XCTSkip("set RENDER_FEEDBACK=<dir> to render") }
        let app = FeedbackApp(name: "Window Organizer", slug: "windoworganizer", repo: "roypadina/window-organizer",
                              compiledEndpoint: "http://127.0.0.1:8787",
                              diagnostics: { ["Accessibility: granted", "Scope: Current visible context"] },
                              supporterNote: "Tipped on Ko-fi? Add your Ko-fi name and your request goes to the front of my queue.")
        for dark in [false, true] {
            let mode = dark ? "dark" : "light"
            let bg = Color(nsColor: .windowBackgroundColor)
            try render(FeedbackCardView(appName: "Window Organizer", accent: Theme.feedback, onAccent: Theme.onSignal)
                .background(bg), name: "card-\(mode).png", dir: dir, dark: dark)
            for kind in FeedbackKind.allCases {
                let model = FeedbackFormModel(app: app, kind: kind)
                if kind == .bug { model.title = "Minimize All skips a window"; model.details = "A Preview window stays open after Minimize All Windows." }
                try render(FeedbackForm(model: model).background(bg), name: "form-\(kind.rawValue)-\(mode).png", dir: dir, dark: dark)
            }
            let sent = FeedbackFormModel(app: app, kind: .bug)
            sent.phase = .sent(42, URL(string: "https://github.com/roypadina/window-organizer/issues/42")!)
            try render(FeedbackForm(model: sent).background(bg), name: "form-sent-\(mode).png", dir: dir, dark: dark)
            let controller = AppController(preferencesStore: MemoryStore(), permissionsHelper: FakePermissions(), registersShortcuts: false)
            UsageData.endpoint = { "http://127.0.0.1:8787" }
            try render(GeneralSettingsView(controller: controller).appLook().frame(width: 584, height: 900),
                       name: "settings-general-\(mode).png", dir: dir, dark: dark)
        }
    }
}
