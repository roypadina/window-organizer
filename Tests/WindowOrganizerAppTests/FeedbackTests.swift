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

final class FeedbackPromptTests: XCTestCase {
    private let day: TimeInterval = 86400
    private let install = Date(timeIntervalSince1970: 1_800_000_000)

    private func may(_ s: FeedbackPromptState, days: Double, uses: Int = 20, other: Date? = nil) -> Bool {
        s.mayAsk(now: install.addingTimeInterval(days * day), installDate: install, uses: uses, otherCardShownAt: other)
    }

    func testFirstAskNeedsSevenDaysAndTenUses() {
        let s = FeedbackPromptState()
        XCTAssertFalse(may(s, days: 6.9))
        XCTAssertFalse(may(s, days: 8, uses: 9))
        XCTAssertTrue(may(s, days: 7, uses: 10))
    }

    func testSentBugHoldsTipAskUntilNewVersionOrThirtyDays() throws {
        var s = FeedbackPromptState()
        XCTAssertFalse(s.holdsSupportAsk(now: install, appVersion: "0.6.0"))
        s.recordBugSent(now: install, appVersion: "0.6.0")
        XCTAssertTrue(s.holdsSupportAsk(now: install.addingTimeInterval(29 * day), appVersion: "0.6.0"))
        XCTAssertFalse(s.holdsSupportAsk(now: install.addingTimeInterval(30 * day), appVersion: "0.6.0"))
        XCTAssertFalse(s.holdsSupportAsk(now: install.addingTimeInterval(day), appVersion: "0.6.1"))
        let decoded = try JSONDecoder().decode(FeedbackPromptState.self, from: JSONEncoder().encode(s))
        XCTAssertEqual(decoded, s)
        XCTAssertNil(try JSONDecoder().decode(FeedbackPromptState.self, from: Data("{}".utf8)).bugSentAt)
    }

    func testSixtyDaysBetweenAsksAndQuietAfterAnswers() {
        var s = FeedbackPromptState()
        let shown = install.addingTimeInterval(8 * day)
        s.recordShown(shown)
        s.record(.notNow, now: shown)
        XCTAssertFalse(may(s, days: 8 + 59))
        XCTAssertTrue(may(s, days: 8 + 60))
        s.record(.report(.bug), now: shown)
        XCTAssertFalse(may(s, days: 8 + 119))
        XCTAssertTrue(may(s, days: 8 + 120))
    }

    func testNeverIsForeverAndThreeAsksPerInstall() {
        var s = FeedbackPromptState()
        s.record(.never, now: install)
        XCTAssertFalse(may(s, days: 5000))
        s = FeedbackPromptState()
        for i in 0..<3 { s.recordShown(install.addingTimeInterval(Double(10 + i * 100) * day)) }
        XCTAssertFalse(may(s, days: 1000))
    }

    func testFourteenDaysAwayFromTheOtherCard() {
        let other = install.addingTimeInterval(10 * day)
        XCTAssertFalse(may(FeedbackPromptState(), days: 23.9, other: other))
        XCTAssertTrue(may(FeedbackPromptState(), days: 24, other: other))
    }

    func testGitHubFallbackStaysShortForHebrewAndEmoji() {
        let app = FeedbackApp(name: "Window Organizer", slug: "windoworganizer", repo: "roypadina/window-organizer")
        let url = FeedbackClient.githubURL(app, kind: .bug, title: "באג", details: String(repeating: "חלון 🪟 ", count: 600), diagnostics: ["v1"])
        XCTAssertLessThanOrEqual(url.absoluteString.utf8.count, 6000)
        XCTAssertTrue(url.absoluteString.contains("what-happened="))
    }

    func testGitHubFallbackPrefillsTheTemplateField() {
        let app = FeedbackApp(name: "Window Organizer", slug: "windoworganizer", repo: "roypadina/window-organizer")
        let url = FeedbackClient.githubURL(app, kind: .feature, title: "Zoom & Meet", details: "x", diagnostics: ["v1"])
        let items = URLComponents(url: url, resolvingAgainstBaseURL: false)!.queryItems!
        XCTAssertEqual(items.first { $0.name == "template" }?.value, "feature_request.yml")
        XCTAssertEqual(items.first { $0.name == "title" }?.value, "Zoom & Meet")
        XCTAssertEqual(items.first { $0.name == "problem" }?.value, "x\n\nv1")
    }
}

@MainActor
final class UsageDataTests: XCTestCase {
    func testNeverSendsOrCountsUnderXCTest() {
        XCTAssertTrue(UsageData.blocked)
    }

    /// The report is the whole list of what is ever sent: this pins its keys and the settings snapshot's values.
    func testReportHoldsOnlyTheDocumentedKeys() throws {
        let store = MemoryStore()
        store.value.includedBundleIdentifiers = ["com.secret.included"]
        store.value.excludedBundleIdentifiers = ["com.secret.excluded", "com.other.excluded"]
        let controller = AppController(preferencesStore: store, permissionsHelper: FakePermissions(), registersShortcuts: false)
        let settings = controller.usageSettings()
        let report = UsageData.report(installDate: Date(timeIntervalSinceNow: -10 * 86400), settings: settings,
                                      counts: ["minimizeAllWindows": 3], now: Date())
        XCTAssertEqual(Set(report.keys), ["app", "install", "day", "version", "build", "os", "arch", "lang",
                                          "installAge", "settings", "counts", "otherApps"])
        XCTAssertEqual(Set(settings.keys), ["scope", "forceQuitAsks", "shortcutsChanged", "appsIncluded", "appsExcluded",
                                            "accessibility", "launchAtLogin", "shortcutsOff", "shortcutMinimize", "shortcutClose", "shortcutQuit", "shortcutForceQuit"])
        XCTAssertEqual(settings["scope"], "current")
        XCTAssertEqual(settings["appsExcluded"], "1-2")
        XCTAssertEqual(report["installAge"] as? String, "8-30")
        let text = String(data: try JSONSerialization.data(withJSONObject: report), encoding: .utf8)!
        XCTAssertFalse(text.contains("secret"))
        XCTAssertFalse(text.contains("com.other"))
        // The relay accepts values of 1-16 characters from [A-Za-z0-9+.-] only.
        XCTAssertTrue(settings.values.allSatisfy { $0.range(of: "^[A-Za-z0-9+.-]{1,16}$", options: .regularExpression) != nil })
    }

    func testBuckets() {
        XCTAssertEqual(UsageData.bucket(0), "0")
        XCTAssertEqual(UsageData.bucket(4), "3-5")
        XCTAssertEqual(UsageData.bucket(50), "11+")
    }
}
