import PadinaDesignSystem
import SwiftUI
import WindowOrganizerCore

struct ShortcutsSettingsView: View {
    @ObservedObject var controller: AppController
    @State private var hint: String?

    var body: some View {
        PDPane {
            PDGroup(caption: "Click a shortcut and press the new keys. Esc cancels, Delete removes it.") {
                ForEach(OrganizerAction.allCases) { action in
                    PDLine(action.title, problem: controller.unavailableShortcuts.contains(action)
                        ? "macOS refused this shortcut: another app already uses it. Record a different one." : "") {
                        ShortcutRecorder(action: action, controller: controller, hint: $hint)
                    }
                }
                if let hint {  // why the last keys were not taken
                    PDBlock { PDProblem(hint) }
                }
            }

            PDGroup {
                PDBlock {
                    Button("Restore Defaults") {
                        controller.preferences.shortcuts = OrganizerPreferences.defaults.shortcuts
                        hint = nil
                    }
                    .pdButton(tip: "The four shortcuts the app came with")
                }
            }
        }
    }
}

struct BehaviorSettingsView: View {
    @ObservedObject var controller: AppController

    var body: some View {
        PDPane {
            PDGroup(caption: "All Spaces and displays is best effort: macOS has no public API for Spaces. Force Quit Apps always asks for confirmation.") {
                PDPicker("Action scope", radio: true, selection: $controller.preferences.scope) {
                    ForEach(ActionScope.allCases) { scope in
                        Text(scope.title).tag(scope)
                    }
                }
            }
        }
    }
}

struct AppsSettingsView: View {
    @ObservedObject var controller: AppController
    @Binding var filter: AppListFilter
    @Environment(\.pdTheme) private var theme

    var body: some View {
        let allApps = controller.runningApps()
        let resolver = controller.targetResolver()
        let apps = filter.apply(to: allApps, resolver: resolver)

        PDPane(scrolls: false) {
            PDGroup(caption: "**Default** follows the built-in rules: Dock apps are targeted; Finder, System Settings, menu bar apps and background processes are skipped. **Include** always targets an app, **Exclude** never touches it.") {
                PDBlock {
                    VStack(alignment: .leading, spacing: 8) {
                        TextField("Search", text: $filter.query, prompt: theme.example("Search name or bundle ID"))
                            .labelsHidden()
                            .pdField()
                            .accessibilityLabel("Search")

                        HStack {
                            Picker("Kind", selection: $filter.kind) {
                                ForEach(AppListFilter.Kind.allCases) { Text($0.title).tag($0) }
                            }
                            Picker("Developer", selection: $filter.source) {
                                ForEach(AppListFilter.Source.allCases) { Text($0.title).tag($0) }
                            }
                            Picker("Status", selection: $filter.status) {
                                ForEach(AppListFilter.Status.allCases) { Text($0.title).tag($0) }
                            }
                        }
                        .labelsHidden()
                    }
                }

                List(apps) { app in
                    HStack {
                        Image(nsImage: NSRunningApplication(processIdentifier: app.processIdentifier)?.icon
                            ?? NSWorkspace.shared.icon(for: .application))
                            .resizable()
                            .frame(width: 24, height: 24)
                            .accessibilityHidden(true)

                        VStack(alignment: .leading) {
                            Text(app.localizedName).font(PDType.rowTitle).lineLimit(1)
                            Text(app.bundleIdentifier)
                                .font(PDType.small)
                                .foregroundStyle(theme.secondaryInk)
                                .lineLimit(1)
                        }

                        Spacer()

                        Text(resolver.isEligible(app) ? "Targeted" : "Skipped")
                            .font(PDType.small)
                            .foregroundStyle(resolver.isEligible(app) ? theme.ink : theme.secondaryInk)

                        Picker("\(app.localizedName) rule", selection: Binding(
                            get: { controller.inclusionState(for: app.bundleIdentifier) },
                            set: { controller.setInclusionState($0, for: app.bundleIdentifier) }
                        )) {
                            ForEach(AppRuleState.allCases) { state in
                                Text(state.title).tag(state)
                            }
                        }
                        .pickerStyle(.menu)
                        .labelsHidden()
                        .help("Default: follow the built-in rules. Include: always target. Exclude: never touch.")
                        .frame(width: 110)
                    }
                    .pdItem(selected: false, rowHeight: 40)
                    .overlay(alignment: .top) { theme.stroke.frame(height: 1).padding(.horizontal, 6) }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
                .environment(\.defaultMinListRowHeight, 40)
                .frame(minHeight: 160, maxHeight: .infinity)
                .overlay {
                    if apps.isEmpty { PDNothing("No matching apps") }
                }

                PDBlock {
                    Text("Showing \(apps.count) of \(allApps.count) running")
                        .font(PDType.small)
                        .foregroundStyle(theme.secondaryInk)
                }
            }
        }
    }
}

struct GeneralSettingsView: View {
    @ObservedObject var controller: AppController
    @State private var usageData = UsageData.enabled
    @Environment(\.pdTheme) private var theme

    var body: some View {
        PDPane {
            PDGroup("Startup") {
                LaunchAtLoginToggle()
            }

            PDGroup("Permissions", caption: "Needed for Minimize and Close. Quit and Force Quit work without it.") {
                PDLine("Accessibility") {
                    if controller.isAccessibilityGranted {
                        PDPill("Granted", symbol: "checkmark.circle.fill", role: .ready)
                    } else {
                        HStack {
                            PDPill("Not granted", symbol: "exclamationmark.triangle.fill", role: .fix)
                            Button("Grant Access…") {
                                controller.grantAccessibility()
                            }
                            .pdButton(small: true, tip: "Opens System Settings > Privacy & Security")
                        }
                    }
                }
            }

            PDGroup("Status") {
                PDLine("Last action") {
                    Text(controller.statusMessage)
                        .foregroundStyle(theme.secondaryInk)
                }
            }

            if !UsageData.endpoint().isEmpty {  // builds without a relay send nothing, so no switch either
                PDGroup("Usage Data", caption: "Once a day: app version, macOS version, how the app was installed, its update settings, which settings are on and counts such as actions run, launches and Settings opened, and which of my other apps are installed, with a random ID that isn't tied to you or your Mac. Never the names of any other apps, or window titles. Turning this off deletes the ID.") {
                    PDToggle("Share anonymous usage data", isOn: $usageData)
                        .onChange(of: usageData) { _, on in UsageData.enabled = on }
                }
            }

            PDGroup("About") {
                PDBlock {
                    HStack(spacing: 12) {
                        Image(nsImage: NSApp.applicationIconImage)
                            .resizable()
                            .frame(width: 56, height: 56)
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Window Organizer").font(PDType.title)
                            Text("Version " + (Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "dev"))
                                .foregroundStyle(theme.secondaryInk)
                            Button("Check for Updates…") { Updates.check() }
                                .pdButton(small: true, tip: "Look for a newer version")
                        }
                    }
                }
                PDBlock {
                    HStack {
                        Button("About Window Organizer…") { AboutWindow.show() }
                            .pdButton(tip: "Version, links and how to help")
                        Button("Welcome Guide…") { WelcomeWindow.show() }
                            .pdButton(tip: "The first-launch window again")
                        Button("Support on Ko-fi ☕") {
                            NSWorkspace.shared.open(WindowOrganizerApp.koFiURL)
                        }
                        .pdButton(tip: "Open ko-fi.com in the browser")
                    }
                }
            }
        }
        .onAppear { controller.refreshPermissions(); usageData = UsageData.enabled }
        // Flip to Granted on its own after the user enables it in System Settings.
        .onReceive(Timer.publish(every: 2, on: .main, in: .common).autoconnect()) { _ in
            if !controller.isAccessibilityGranted { controller.refreshPermissions() }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            controller.refreshPermissions()
        }
    }
}
