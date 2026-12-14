import SwiftUI
#if !APP_STORE && canImport(Sparkle)
import Sparkle
#endif

struct SettingsView: View {
    @Bindable var model: GitStrideModel
    private enum Pane: String {
        case github, general, shortcuts

        var height: CGFloat {
            switch self {
            case .github, .general: 360
            case .shortcuts: 500
            }
        }
    }

    @AppStorage("selectedSettingsPane") private var selectedTab = Pane.general

    var body: some View {
        TabView(selection: $selectedTab) {
            GitHubSettingsView(model: model)
                .tabItem { Label("GitHub", systemImage: "person.crop.circle") }
                .tag(Pane.github)

            GeneralSettingsView(model: model)
                .tabItem {
                    Label("General", systemImage: "gear")
                }
                .tag(Pane.general)

            ShortcutsSettingsView()
                .tabItem {
                    Label("Shortcuts", systemImage: "keyboard")
                }
                .tag(Pane.shortcuts)
        }
        .frame(width: 520, height: selectedTab.height)
        .onAppear {
            if UserDefaults.standard.string(forKey: "selectedSettingsPane") == "automation" {
                selectedTab = .github
            }
        }
    }
}

struct GeneralSettingsView: View {
    @Bindable var model: GitStrideModel
    @AppStorage("autoCheckForUpdates") private var autoCheckForUpdates = true

    var body: some View {
        Form {
            Section {
                Toggle(
                    "Monitor Followed Projects",
                    isOn: Binding(
                        get: { model.monitoringEnabled },
                        set: { enabled in
                            Task { await model.setMonitoringEnabled(enabled) }
                        }
                    )
                )

                Picker(
                    "Check interval",
                    selection: Binding(
                        get: { model.monitoringIntervalMinutes },
                        set: { minutes in
                            Task { await model.updateMonitoringSchedule(intervalMinutes: minutes) }
                        }
                    )
                ) {
                    Text("5 minutes").tag(5)
                    Text("15 minutes").tag(15)
                    Text("30 minutes").tag(30)
                }
                .disabled(!model.monitoringEnabled)

                LabeledContent("Quiet hours") {
                    HStack(spacing: 8) {
                        Picker(
                            "Start time",
                            selection: Binding(
                                get: { model.quietStartHour },
                                set: { hour in
                                    Task { await model.updateMonitoringSchedule(quietStartHour: hour) }
                                }
                            )
                        ) {
                            ForEach(0..<24, id: \.self) { hour in
                                Text(hourLabel(hour)).tag(hour)
                            }
                        }
                        .labelsHidden()
                        .fixedSize()

                        Text("to")
                            .foregroundStyle(.secondary)

                        Picker(
                            "End time",
                            selection: Binding(
                                get: { model.quietEndHour },
                                set: { hour in
                                    Task { await model.updateMonitoringSchedule(quietEndHour: hour) }
                                }
                            )
                        ) {
                            ForEach(0..<24, id: \.self) { hour in
                                Text(hourLabel(hour)).tag(hour)
                            }
                        }
                        .labelsHidden()
                        .fixedSize()
                    }
                }
                .disabled(!model.monitoringEnabled)

                if let status = model.monitoringStatus {
                    Text(status)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                if model.mutedProjectCount > 0 {
                    Button("Clear \(model.mutedProjectCount) Muted Projects") {
                        model.clearMutedProjects()
                    }
                }
            } header: {
                Text("Monitoring")
            }

            #if !APP_STORE
            Section {
                Toggle("Automatically check for updates", isOn: $autoCheckForUpdates)
                    .onChange(of: autoCheckForUpdates) { _, newValue in
                        #if !APP_STORE && canImport(Sparkle)
                        UpdateController.shared.automaticallyChecksForUpdates = newValue
                        #endif
                    }

                #if !APP_STORE && canImport(Sparkle)
                Button("Check for Updates…") {
                    UpdateController.shared.checkForUpdates()
                }
                .buttonStyle(.bordered)
                #endif
            } header: {
                Text("Updates")
            }
            #endif

        }
        .formStyle(.grouped)
        .onAppear {
            #if !APP_STORE && canImport(Sparkle)
            UpdateController.shared.automaticallyChecksForUpdates = autoCheckForUpdates
            #endif
        }
    }

    private func hourLabel(_ hour: Int) -> String {
        DateComponents(calendar: .current, hour: hour)
            .date?
            .formatted(date: .omitted, time: .shortened) ?? "\(hour):00"
    }
}

struct ShortcutsSettingsView: View {
    var body: some View {
        Form {
            Section {
                ForEach([WorkspaceShortcut.palette, .find, .refresh, .refreshProjects, .newProject, .addItem, .inspector]) { shortcut in
                    KeyboardShortcutRow(keys: [shortcut.label], description: shortcut.title)
                }
                KeyboardShortcutRow(keys: ["⌘", ","], description: String(localized: "Open Settings"))
            } header: {
                Text("In GitStride")
            } footer: {
                Text("Available shortcuts depend on the active window and view. Shortcuts are shown for reference and can’t be edited here.")
            }
            Section {
                ForEach([WorkspaceShortcut.createItem, .status, .assignees, .labels, .priority, .edit, .copyLink]) { shortcut in
                    KeyboardShortcutRow(keys: [shortcut.label], description: shortcut.title)
                }
            } header: {
                Text("Item Actions")
            } footer: {
                Text("Use the arrow keys to focus a card or roadmap item, select a table row, or open an item. Shortcuts depend on your permissions and are inactive while typing. Press C to add an item in an editable project view.")
            }
            Section {
                KeyboardShortcutRow(keys: ["→"], description: String(localized: "Enter project from sidebar"))
                KeyboardShortcutRow(keys: ["↑", "↓"], description: String(localized: "Move between items"))
                KeyboardShortcutRow(keys: ["←", "→"], description: String(localized: "Switch board columns"))
                KeyboardShortcutRow(keys: ["↩"], description: String(localized: "Open item details"))
                KeyboardShortcutRow(keys: ["Esc"], description: String(localized: "Return from details or clear selection"))
                KeyboardShortcutRow(keys: ["X"], description: String(localized: "Toggle item selection"))
                KeyboardShortcutRow(keys: ["⇧↑ / ⇧↓"], description: String(localized: "Extend selection"))
                KeyboardShortcutRow(keys: ["⌘", "A"], description: String(localized: "Select visible items"))
                KeyboardShortcutRow(keys: ["Space"], description: String(localized: "Toggle item in selection mode"))
            } header: {
                Text("Navigation & Selection")
            } footer: {
                Text("Tab moves between controls. Pressing Escape from item details returns to the list and restores focus to that item.")
            }
            Section {
                KeyboardShortcutRow(keys: ["⌘", "E"], description: String(localized: "Edit title and description"))
                KeyboardShortcutRow(keys: ["⌘", "P"], description: String(localized: "Toggle Markdown preview"))
                KeyboardShortcutRow(keys: ["⌘", "S"], description: String(localized: "Save changes"))
                KeyboardShortcutRow(keys: ["⌘", "↩"], description: String(localized: "Submit Add to Project form"))
                KeyboardShortcutRow(keys: ["Esc"], description: String(localized: "Cancel editing"))
            } header: {
                Text("Editing")
            }
            Section {
                KeyboardShortcutRow(keys: ["⌘", "←"], description: String(localized: "Previous status tab"))
                KeyboardShortcutRow(keys: ["⌘", "→"], description: String(localized: "Next status tab"))
                KeyboardShortcutRow(keys: [WorkspaceShortcut.refresh.label], description: WorkspaceShortcut.refresh.title)
                KeyboardShortcutRow(keys: [">", " … ", "↩"], description: String(localized: "Add to Project from search"))
            } header: {
                Text("In the Menu Bar Popover")
            } footer: {
                Text("Status navigation and refresh work outside text fields. To add an item, start the search text with > and press Return to open Add to Project when the current project is editable.")
            }
        }
        .formStyle(.grouped)
    }
}

private struct KeyboardShortcutRow: View {
    let keys: [String]
    let description: String

    var body: some View {
        LabeledContent(description) {
            Text(keys.joined())
                .font(.body.monospaced())
                .foregroundStyle(.secondary)
                .fixedSize()
        }
    }
}

struct AboutView: View {
    private let appVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
    private let buildNumber = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
    #if APP_STORE
    @State private var support = SupportPurchaseModel.shared
    #endif

    var body: some View {
        VStack(spacing: 12) {
            Image(nsImage: NSApplication.shared.applicationIconImage)
                .resizable()
                .frame(width: 64, height: 64)
                .accessibilityHidden(true)

            Text("GitStride · 迹程")
                .font(.system(size: 24, weight: .bold))

            Text("Version \(appVersion) (\(buildNumber))")
                .font(.system(size: 12))
                .foregroundStyle(.secondary)

            Text("Native macOS app for GitHub Projects")
                .font(.system(size: 13))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            Text("Not affiliated with GitHub, Inc.")
                .font(.system(size: 11))
                .foregroundStyle(.tertiary)
                .multilineTextAlignment(.center)

            HStack(spacing: 16) {
                Link(destination: URL(string: "https://github.com/zwyyy456")!) {
                    Text("github.com/zwyyy456")
                        .font(.system(size: 12))
                }
                .onHover { hovering in
                    if hovering { NSCursor.pointingHand.push() } else { NSCursor.pop() }
                }
            }
            .foregroundStyle(.blue)
            .padding(.top, 8)

            #if APP_STORE
            VStack(spacing: 8) {
                Text("All features are free. Support is optional.")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)

                if let product = support.product {
                    Button(String(localized: "Support GitStride") + " · " + product.displayPrice) {
                        Task { await support.purchase() }
                    }
                    .disabled(support.isPurchasing)
                } else if support.isLoading {
                    ProgressView("Loading support option…")
                        .controlSize(.small)
                }

                if let status = support.status {
                    Text(status)
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
            }
            .padding(.top, 8)
            #endif

            Text("© 2025 zwyyy456 · MIT License")
                .font(.system(size: 11))
                .foregroundStyle(.tertiary)
                .padding(.top, 8)
        }
        .padding(24)
        .frame(width: 420)
        #if APP_STORE
        .task { await support.loadProduct() }
        #endif
    }
}
