import AppKit
import Combine
import Foundation
import ServiceManagement
import WindowOrganizerCore

@MainActor
final class AppController: ObservableObject {
    @Published var preferences: OrganizerPreferences {
        didSet {
            preferencesStore.save(preferences)
            applyShortcuts()
        }
    }

    @Published private(set) var isAccessibilityGranted: Bool
    /// The action whose shortcut is being recorded. Global hot keys are paused meanwhile,
    /// so pressing the current combo is captured instead of firing the action.
    @Published var recordingAction: OrganizerAction? {
        didSet {
            applyShortcuts()
        }
    }
    /// Actions whose shortcut macOS refused, usually because another app already owns it.
    @Published private(set) var unavailableShortcuts: Set<OrganizerAction> = []
    @Published var statusMessage: String = "Ready"
    @Published private(set) var supportPromptShowing = false  // mirrored in the menu: the card never takes keyboard focus
    @Published private(set) var feedbackCardShowing = false  // same, for the "tell me what's missing" card

    private let preferencesStore: PreferencesPersisting
    private let permissionsHelper: PermissionsHelping
    private let actionEngine: WindowActionEngine
    private var shortcutManager: GlobalShortcutManager?
    private var workspaceObservers: [NSObjectProtocol] = []
    private var supportPromptTask: Task<Void, Never>?  // the pending ~3 s try after the last clean-up

    init(
        preferencesStore: PreferencesPersisting = UserDefaultsPreferencesStore(),
        permissionsHelper: PermissionsHelping = PermissionsHelper(),
        actionEngine: WindowActionEngine? = nil,  // nil = the real one (a default argument can't call a main-actor init in Swift 5 mode)
        registersShortcuts: Bool = true // false only for offscreen screenshot rendering
    ) {
        self.preferencesStore = preferencesStore
        self.permissionsHelper = permissionsHelper
        self.actionEngine = actionEngine ?? WindowActionEngine()

        let loadedPreferences = preferencesStore.load()
        preferences = loadedPreferences
        isAccessibilityGranted = permissionsHelper.isAccessibilityTrusted
        shortcutManager = registersShortcuts ? GlobalShortcutManager { [weak self] action in
            self?.perform(action)
        } : nil
        applyShortcuts()

        // Keep the Settings → Apps list current as apps launch and quit.
        let center = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.didLaunchApplicationNotification, NSWorkspace.didTerminateApplicationNotification] {
            workspaceObservers.append(center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.objectWillChange.send() }
            })
        }
    }

    private func applyShortcuts() {
        guard let shortcutManager else { return }
        if recordingAction == nil {
            unavailableShortcuts = shortcutManager.updateShortcuts(preferences.shortcuts)
        } else {
            shortcutManager.updateShortcuts([:])
        }
    }

    func perform(_ action: OrganizerAction) {
        // A support card still unanswered when the next bulk action starts counts as "Ask me in 2 weeks".
        if supportPromptShowing { SupportPanel.respond(.snooze); SupportPanel.close() }
        if feedbackCardShowing { FeedbackCardPanel.answer(.notNow) }
        supportPromptTask?.cancel()  // mid-action again: the wait restarts after this one
        refreshPermissions()

        let policy = ActionPolicy(preferences: preferences)
        if policy.requiresAccessibilityPermission(for: action),
           !permissionsHelper.isAccessibilityTrusted {
            grantAccessibility()
            statusMessage = "Accessibility permission is required for \(action.title)"
            return
        }

        if policy.requiresConfirmation(for: action),
           !confirmForceQuit() {
            statusMessage = "Force quit cancelled"
            return
        }

        let result = actionEngine.perform(action, preferences: preferences)
        statusMessage = result.statusMessage
        UsageData.count(action.rawValue)
        countCleanUp(result)
    }

    // MARK: Ko-fi support card (UserDefaults; counting starts with the version that ships the card)

    static let supportInstallDateKey = "supportInstallDate"
    private static let bulkActionsKey = "supportBulkActions"
    private static let windowsTidiedKey = "supportWindowsTidied"
    private static let supportPromptKey = "supportPrompt"
    static var appVersion: String { Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0" }

    private var supportPrompt: SupportPromptState {
        get {
            UserDefaults.standard.data(forKey: Self.supportPromptKey)
                .flatMap { try? JSONDecoder().decode(SupportPromptState.self, from: $0) } ?? SupportPromptState()
        }
        set { UserDefaults.standard.set(try? JSONEncoder().encode(newValue), forKey: Self.supportPromptKey) }
    }

    /// The success moment: a bulk action that changed something. Counted, then (not after force quit) the card gets one try ~3 s later.
    private func countCleanUp(_ result: ActionResult) {
        guard result.affectedCount > 0 else { return }
        let defaults = UserDefaults.standard
        defaults.set(defaults.integer(forKey: Self.bulkActionsKey) + 1, forKey: Self.bulkActionsKey)
        if result.action == .minimizeAllWindows || result.action == .closeAllWindows {  // counts windows; quit counts apps
            defaults.set(defaults.integer(forKey: Self.windowsTidiedKey) + result.affectedCount, forKey: Self.windowsTidiedKey)
        }
        guard result.action != .forceQuitApps else { return }  // counted, but never ask right after a force quit
        supportPromptTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(3))
            guard !Task.isCancelled, result.quitting.allSatisfy(\.isTerminated) else { return }
            self?.maybeShowSupportPrompt()
        }
    }

    /// One try per clean-up; a guard that fails drops this chance, the next clean-up tries again.
    private func maybeShowSupportPrompt(now: Date = Date()) {
        // Not now: one of our windows or the update window open (.regular), a dialog or shortcut recording in progress, nobody at the desk, or a call.
        let bulkActions = UserDefaults.standard.integer(forKey: Self.bulkActionsKey)
        guard !supportPromptShowing, !feedbackCardShowing, NSApp.activationPolicy() == .accessory, NSApp.modalWindow == nil, recordingAction == nil,
              SupportPanel.idleSeconds() <= 120, !SupportPanel.micInUse(),
              let installDate = UserDefaults.standard.object(forKey: Self.supportInstallDateKey) as? Date
        else { return }
        // Feedback card first (it asks for words, not money); the two cards stay ≥ 14 days apart.
        if feedbackPrompt.mayAsk(now: now, installDate: installDate, uses: bulkActions, otherCardShownAt: supportPrompt.shownAt.max()) {
            feedbackPrompt.recordShown(now)
            return presentFeedbackCard()
        }
        if let feedbackShown = feedbackPrompt.shownAt.max(), now < feedbackShown.addingTimeInterval(14 * 86400) { return }
        if feedbackPrompt.holdsSupportAsk(now: now, appVersion: Self.appVersion) { return }
        guard supportPrompt.mayAsk(now: now, installDate: installDate, bulkActions: bulkActions, appVersion: Self.appVersion)
        else { return }
        supportPrompt.recordShown(now)
        presentSupportPrompt()
    }

    // MARK: Feedback card + usage data

    private static let feedbackPromptKey = "feedbackPrompt"

    private var feedbackPrompt: FeedbackPromptState {
        get {
            UserDefaults.standard.data(forKey: Self.feedbackPromptKey)
                .flatMap { try? JSONDecoder().decode(FeedbackPromptState.self, from: $0) } ?? FeedbackPromptState()
        }
        set { UserDefaults.standard.set(try? JSONEncoder().encode(newValue), forKey: Self.feedbackPromptKey) }
    }

    /// `record: false` = the ⌥ menu preview: the real card, but the ask bookkeeping stays untouched.
    func presentFeedbackCard(record: Bool = true) {
        guard !feedbackCardShowing, !supportPromptShowing else { return }
        feedbackCardShowing = true
        FeedbackCardPanel.show(appName: "Window Organizer", accent: Theme.feedback, onAccent: Theme.onSignal,
                               hasRelay: !FeedbackWindow.app.endpoint.isEmpty,
                               giveUp: { SupportPanel.idleSeconds() > 120 || SupportPanel.micInUse() },
                               onAnswer: { [weak self] answer in self?.answerFeedbackCard(answer, record: record) },
                               onClosed: { [weak self] in self?.feedbackCardShowing = false })
    }

    func recordBugSent() { feedbackPrompt.recordBugSent(now: Date(), appVersion: Self.appVersion) }

    private func answerFeedbackCard(_ answer: FeedbackPromptState.Answer, record: Bool) {
        if case .report(let kind) = answer { FeedbackWindow.show(kind) }
        guard record else { return }
        let name = switch answer { case .report: "feedbackCard_report"; case .notNow: "feedbackCard_notNow"; case .never: "feedbackCard_never" }
        UsageData.count(name)
        feedbackPrompt.record(answer, now: Date())
    }

    /// Settings snapshot for the daily usage report: booleans, enums and buckets only. Never app names or bundle ids.
    func usageSettings() -> [String: String] {
        let p = preferences
        func shortcut(_ a: OrganizerAction) -> String {  // never the keys
            guard let s = p.shortcuts[a] else { return "off" }
            return s == OrganizerPreferences.defaults.shortcuts[a] ? "default" : "custom"
        }
        return [
            "scope": p.scope == .currentVisibleContext ? "current" : "allSpaces",
            "forceQuitAsks": String(p.forceQuitRequiresConfirmation),
            "shortcutsChanged": String(p.shortcuts != OrganizerPreferences.defaults.shortcuts),
            "appsIncluded": UsageData.bucket(p.includedBundleIdentifiers.count),
            "appsExcluded": UsageData.bucket(p.excludedBundleIdentifiers.count),
            "accessibility": String(permissionsHelper.isAccessibilityTrusted),
            "launchAtLogin": String(SMAppService.mainApp.status == .enabled),
            "shortcutsOff": UsageData.bucket(OrganizerAction.allCases.filter { p.shortcuts[$0] == nil }.count),
            "shortcutMinimize": shortcut(.minimizeAllWindows),
            "shortcutClose": shortcut(.closeAllWindows),
            "shortcutQuit": shortcut(.quitApps),
            "shortcutForceQuit": shortcut(.forceQuitApps),
        ]
    }

    /// Once an hour is plenty: `sendIfDue` sends at most one report per UTC day. Started once, from the app.
    func startUsageReports() {
        Task { [weak self] in
            while let self {
                UsageData.sendIfDue(installDate: UserDefaults.standard.object(forKey: Self.supportInstallDateKey) as? Date,
                                    settings: self.usageSettings())
                try? await Task.sleep(for: .seconds(3600))
            }
        }
    }

    /// `record: false` = the ⌥ menu preview: shows the real card but never touches the ask bookkeeping.
    func presentSupportPrompt(record: Bool = true) {
        guard !supportPromptShowing, !feedbackCardShowing else { return }
        supportPromptShowing = true
        SupportPanel.show(bulkActions: UserDefaults.standard.integer(forKey: Self.bulkActionsKey),
                          windowsTidied: UserDefaults.standard.integer(forKey: Self.windowsTidiedKey),
                          since: UserDefaults.standard.object(forKey: Self.supportInstallDateKey) as? Date ?? Date(),
                          onAnswer: { [weak self] answer in self?.answerSupportPrompt(answer, record: record) },
                          onClosed: { [weak self] in self?.supportPromptShowing = false })
    }

    private func answerSupportPrompt(_ answer: SupportPromptState.Answer, record: Bool) {
        if answer == .support { NSWorkspace.shared.open(WindowOrganizerApp.koFiURL) }
        guard record else { return }
        let name = switch answer { case .support: "supportCard_tip"; case .snooze: "supportCard_snooze"; case .never: "supportCard_never" }
        UsageData.count(name)
        supportPrompt.record(answer, now: Date(), appVersion: Self.appVersion)
    }

    func refreshPermissions() {
        isAccessibilityGranted = permissionsHelper.isAccessibilityTrusted
    }

    /// macOS shows its prompt only once per signature, so also open the pane for repeat clicks.
    func grantAccessibility() {
        permissionsHelper.requestAccessibilityPermissionPrompt()
        permissionsHelper.openAccessibilitySettings()
        refreshPermissions()
    }

    func openAccessibilitySettings() {
        permissionsHelper.openAccessibilitySettings()
        refreshPermissions()
    }

    func requestAccessibilityPermissionPrompt() {
        permissionsHelper.requestAccessibilityPermissionPrompt()
        refreshPermissions()
    }

    func runningApps() -> [RunningAppDescriptor] {
        NSWorkspace.shared.runningApplications.compactMap(RunningAppDescriptor.init(application:))
            .sorted { lhs, rhs in
                lhs.localizedName.localizedCaseInsensitiveCompare(rhs.localizedName) == .orderedAscending
            }
    }

    func targetResolver() -> TargetResolver {
        TargetResolver(
            preferences: preferences,
            currentBundleIdentifier: Bundle.main.bundleIdentifier ?? "com.padina.window-organizer"
        )
    }

    func inclusionState(for bundleIdentifier: String) -> AppRuleState {
        if preferences.includedBundleIdentifiers.contains(bundleIdentifier) {
            return .included
        }
        if preferences.excludedBundleIdentifiers.contains(bundleIdentifier) {
            return .excluded
        }
        return .default
    }

    func setInclusionState(_ state: AppRuleState, for bundleIdentifier: String) {
        preferences.includedBundleIdentifiers.remove(bundleIdentifier)
        preferences.excludedBundleIdentifiers.remove(bundleIdentifier)

        switch state {
        case .default:
            break
        case .included:
            preferences.includedBundleIdentifiers.insert(bundleIdentifier)
        case .excluded:
            preferences.excludedBundleIdentifiers.insert(bundleIdentifier)
        }
    }

    private func confirmForceQuit() -> Bool {
        let alert = NSAlert()
        alert.messageText = "Force quit apps?"
        alert.informativeText = "This immediately terminates targeted apps and can discard unsaved work."
        alert.alertStyle = .critical
        alert.addButton(withTitle: "Force Quit")
        alert.addButton(withTitle: "Cancel")
        // Forceful: hotkey or menu (user action); on macOS 14+ the front app can refuse activate() (alert behind).
        NSApp.activate(ignoringOtherApps: true)  // inactive .accessory app, usually right after a global hotkey: show the alert in front
        return alert.runModal() == .alertFirstButtonReturn
    }
}

enum AppRuleState: String, CaseIterable, Identifiable {
    case `default`
    case included
    case excluded

    var id: String { rawValue }

    var title: String {
        switch self {
        case .default: "Default"
        case .included: "Include"
        case .excluded: "Exclude"
        }
    }
}

extension RunningAppDescriptor {
    init?(application: NSRunningApplication) {
        guard let bundleIdentifier = application.bundleIdentifier else {
            return nil
        }

        self.init(
            bundleIdentifier: bundleIdentifier,
            localizedName: application.localizedName ?? bundleIdentifier,
            processIdentifier: application.processIdentifier,
            activationPolicy: AppActivationPolicy(application.activationPolicy)
        )
    }
}

extension AppActivationPolicy {
    init(_ policy: NSApplication.ActivationPolicy) {
        switch policy {
        case .regular:
            self = .regular
        case .accessory:
            self = .accessory
        case .prohibited:
            self = .prohibited
        @unknown default:
            self = .prohibited
        }
    }
}
