import SwiftUI
import WindowOrganizerCore

struct ShortcutsSettingsView: View {
    @ObservedObject var controller: AppController
    @State private var hint: String?

    var body: some View {
        Form {
            Section {
                ForEach(OrganizerAction.allCases) { action in
                    LabeledContent {
                        ShortcutRecorder(action: action, controller: controller, hint: $hint)
                    } label: {
                        HStack(spacing: 6) {
                            Text(action.title)
                            if controller.unavailableShortcuts.contains(action) {
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .foregroundStyle(.orange)
                                    .help("macOS refused this shortcut: another app already uses it. Record a different one.")
                            }
                        }
                    }
                }
            } footer: {
                VStack(alignment: .leading, spacing: 4) {
                    Text(hint ?? "Click a shortcut and press the new keys. Esc cancels, Delete removes it.")
                        .foregroundStyle(hint == nil ? Color.secondary : Color.primary)
                    if !controller.unavailableShortcuts.isEmpty {
                        Label {
                            Text("marks a shortcut another app already uses; it won't work until you change it.")
                        } icon: {
                            Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.orange)
                        }
                    }
                }
            }

            Section {
                Button("Restore Defaults") {
                    controller.preferences.shortcuts = OrganizerPreferences.defaults.shortcuts
                    hint = nil
                }
            }
        }
        .formStyle(.grouped)
    }
}

struct BehaviorSettingsView: View {
    @ObservedObject var controller: AppController

    var body: some View {
        Form {
            Section {
                Picker("Action scope", selection: $controller.preferences.scope) {
                    ForEach(ActionScope.allCases) { scope in
                        Text(scope.title).tag(scope)
                    }
                }
                .pickerStyle(.radioGroup)
            } footer: {
                Text("All Spaces and displays is best effort: macOS has no public API for Spaces. Force Quit Apps always asks for confirmation.")
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }
}

struct AppsSettingsView: View {
    @ObservedObject var controller: AppController
    @State private var filter = AppListFilter()

    var body: some View {
        let allApps = controller.runningApps()
        let resolver = controller.targetResolver()
        let apps = filter.apply(to: allApps, resolver: resolver)

        VStack(alignment: .leading, spacing: 10) {
            TextField("Search", text: $filter.query, prompt: Text("Search name or bundle ID"))
                .textFieldStyle(.roundedBorder)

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

            Text("**Default** follows the built-in rules: Dock apps are targeted; Finder, System Settings, menu bar apps and background processes are skipped. **Include** always targets an app, **Exclude** never touches it.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            List(apps) { app in
                HStack {
                    Image(nsImage: NSRunningApplication(processIdentifier: app.processIdentifier)?.icon
                        ?? NSWorkspace.shared.icon(for: .application))
                        .resizable()
                        .frame(width: 20, height: 20)
                        .accessibilityHidden(true)

                    VStack(alignment: .leading) {
                        Text(app.localizedName)
                        Text(app.bundleIdentifier)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    Text(resolver.isEligible(app) ? "Targeted" : "Skipped")
                        .font(.caption)
                        .foregroundStyle(resolver.isEligible(app) ? .primary : .secondary)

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
            }
            .alternatingRowBackgrounds()
            .frame(minHeight: SettingsLayoutMetrics.appsListMinHeight)
            .overlay {
                if apps.isEmpty {
                    Text("No matching apps")
                        .foregroundStyle(.secondary)
                }
            }

            Text("Showing \(apps.count) of \(allApps.count) running")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding()
    }
}

struct GeneralSettingsView: View {
    @ObservedObject var controller: AppController
    @State private var usageData = UsageData.enabled

    var body: some View {
        Form {
            Section("Startup") {
                LaunchAtLoginToggle()
            }

            Section {
                LabeledContent("Accessibility") {
                    if controller.isAccessibilityGranted {
                        Label {
                            Text("Granted")
                        } icon: {
                            Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                        }
                    } else {
                        HStack {
                            Label {
                                Text("Not granted")
                            } icon: {
                                Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.orange)
                            }
                            Button("Grant Access…") {
                                controller.grantAccessibility()
                            }
                        }
                    }
                }
            } header: {
                Text("Permissions")
            } footer: {
                Text("Needed for Minimize and Close. Quit and Force Quit work without it.")
                    .foregroundStyle(.secondary)
            }

            Section("Status") {
                LabeledContent("Last action") {
                    Text(controller.statusMessage)
                        .foregroundStyle(.secondary)
                }
            }

            if !UsageData.endpoint().isEmpty {  // builds without a relay send nothing, so no switch either
                Section {
                    Toggle("Share anonymous usage data", isOn: $usageData)
                        .onChange(of: usageData) { _, on in UsageData.enabled = on }
                } header: {
                    Text("Usage Data")
                } footer: {
                    Text("Once a day: app version, macOS version, how the app was installed, its update settings, which settings are on and counts such as actions run, launches and Settings opened, and which of my other apps are installed, with a random ID that isn't tied to you or your Mac. Never the names of any other apps, or window titles. Turning this off deletes the ID.")
                        .foregroundStyle(.secondary)
                }
            }

            Section("About") {
                HStack(spacing: 12) {
                    Image(nsImage: NSApp.applicationIconImage)
                        .resizable()
                        .frame(width: 56, height: 56)
                    VStack(alignment: .leading) {
                        Text("Window Organizer").font(.headline)
                        Text("Version " + (Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "dev"))
                            .foregroundStyle(.secondary)
                        Button("Check for Updates…") { Updates.check() }
                    }
                }
                HStack {
                    Button("About Window Organizer…") { AboutWindow.show() }
                    Button("Welcome Guide…") { WelcomeWindow.show() }
                    Button("Support on Ko-fi ☕") {
                        NSWorkspace.shared.open(WindowOrganizerApp.koFiURL)
                    }
                    .buttonStyle(.bordered)
                }
            }
        }
        .formStyle(.grouped)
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
