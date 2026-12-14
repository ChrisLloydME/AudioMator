import SwiftUI
import AppKit

let settingsSelectedTabDefaultsKey = "settings.selectedTab"

enum AppSettingsTab: String, Hashable {
    case general
    case fileAccess
    case interface
    case conflicts
    case logs
    case about
}

private func formattedAboutDescription(copyright: String) -> String {
    let trimmedCopyright = copyright.trimmingCharacters(in: .whitespacesAndNewlines)

    if !trimmedCopyright.isEmpty {
        let copyrightSentence = trimmedCopyright.hasSuffix(".") ? trimmedCopyright : "\(trimmedCopyright)."
        return "\(copyrightSentence) Third-party software includes TagLib, copyright © 2002–2008 Scott Wheeler and TagLib contributors, and other open-source components. See Acknowledgements."
    }

    return "Copyright © 2025-2026 Christopher Lloyd. Third-party software includes TagLib, copyright © 2002–2008 Scott Wheeler and TagLib contributors, and other open-source components. See Acknowledgements."
}

struct SettingsView: View {
    @ObservedObject var viewModel: AudioViewModel
    @ObservedObject var sharedState: SharedState
    @ObservedObject var saveIssueLogStore: SaveIssueLogStore
    let updateController: SparkleUpdateController

    @AppStorage(WelcomeSplashProgress.completionKey, store: AudioMatorTestHost.preferences) private var hasCompletedWelcomeSplash: Bool = false
    @AppStorage(WelcomeSplashProgress.completedVersionKey, store: AudioMatorTestHost.preferences) private var completedWelcomeSplashVersion: Int = 0
    @AppStorage("suppressesUnsavedInspectorDiscardWarning", store: AudioMatorTestHost.preferences) private var suppressesUnsavedInspectorDiscardWarning: Bool = false
    @AppStorage(museAmpSupportEnabledDefaultsKey, store: AudioMatorTestHost.preferences) private var isMuseAmpSupportEnabled: Bool = false
    @AppStorage(settingsSelectedTabDefaultsKey, store: AudioMatorTestHost.preferences) private var selectedTabRawValue: String = AppSettingsTab.general.rawValue

    var body: some View {
        TabView(selection: selectedTabBinding) {
            GeneralSettingsTab(
                showWelcomeScreenOnLaunch: showWelcomeScreenOnLaunchBinding,
                warnBeforeDiscardingInspectorEdits: warnBeforeDiscardingInspectorEditsBinding,
                isMuseAmpSupportEnabled: $isMuseAmpSupportEnabled,
                updateController: updateController,
                onShowWelcomeScreen: showWelcomeScreen
            )
            .tabItem {
                Label("General", systemImage: "gearshape")
            }
            .tag(AppSettingsTab.general)

            InterfaceSettingsTab(
                sharedState: sharedState,
                toolbarButtonVisibilityBinding: toolbarButtonVisibilityBinding(for:),
                columnVisibilityBinding: columnVisibilityBinding(for:),
                isLastVisibleColumn: isLastVisibleColumn,
                metadataFieldVisibilityBinding: metadataFieldVisibilityBinding(for:),
                isLastVisibleMetadataField: isLastVisibleMetadataField
            )
            .tabItem {
                Label("Interface", systemImage: "macwindow")
            }
            .tag(AppSettingsTab.interface)

            FileAccessSettingsTab(viewModel: viewModel)
                .tabItem {
                    Label("Folders", systemImage: "folder")
                }
                .tag(AppSettingsTab.fileAccess)

            ConflictSettingsTab(defaults: viewModel.conflictPolicyDefaults)
                .tabItem {
                    Label(String(localized: "Conflicts"), systemImage: "arrow.triangle.branch")
                }
                .tag(AppSettingsTab.conflicts)

            SaveIssueLogSettingsTab(store: saveIssueLogStore)
                .tabItem {
                    Label("Logs", systemImage: "doc.text.magnifyingglass")
                }
                .tag(AppSettingsTab.logs)

            AboutSettingsTab(aboutDescription: aboutDescription, updateController: updateController)
            .tabItem {
                Label("About", systemImage: "info.circle")
            }
            .tag(AppSettingsTab.about)
        }
        .frame(minWidth: 680, minHeight: 460)
    }

    private var selectedTabBinding: Binding<AppSettingsTab> {
        Binding(
            get: {
                switch selectedTabRawValue {
                case "toolbar", "columns", "inspector":
                    return .interface
                default:
                    return AppSettingsTab(rawValue: selectedTabRawValue) ?? .general
                }
            },
            set: { selectedTabRawValue = $0.rawValue }
        )
    }

    private var showWelcomeScreenOnLaunchBinding: Binding<Bool> {
        Binding(
            get: {
                WelcomeSplashProgress.shouldPresent(
                    hasCompleted: hasCompletedWelcomeSplash,
                    completedVersion: completedWelcomeSplashVersion
                )
            },
            set: { shouldShowOnLaunch in
                hasCompletedWelcomeSplash = !shouldShowOnLaunch
                completedWelcomeSplashVersion = shouldShowOnLaunch ? 0 : WelcomeSplashProgress.currentVersion
            }
        )
    }

    private var warnBeforeDiscardingInspectorEditsBinding: Binding<Bool> {
        Binding(
            get: { !suppressesUnsavedInspectorDiscardWarning },
            set: { suppressesUnsavedInspectorDiscardWarning = !$0 }
        )
    }

    private func showWelcomeScreen() {
        NotificationCenter.default.post(name: .showWelcomeSplash, object: nil)
    }

    private var aboutDescription: String {
        let copyright = (Bundle.main.object(forInfoDictionaryKey: "NSHumanReadableCopyright") as? String)?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""

        return formattedAboutDescription(copyright: copyright)
    }

    private func columnVisibilityBinding(for column: MiddleListColumn) -> Binding<Bool> {
        Binding(
            get: { sharedState.visibleMiddleListColumns.contains(column) },
            set: { isVisible in
                var updatedColumns = sharedState.visibleMiddleListColumns

                if isVisible {
                    updatedColumns.insert(column)
                } else if updatedColumns.count > 1 {
                    updatedColumns.remove(column)
                }

                sharedState.visibleMiddleListColumns = updatedColumns
            }
        )
    }

    private func toolbarButtonVisibilityBinding(for button: ToolbarButtonOption) -> Binding<Bool> {
        Binding(
            get: { sharedState.visibleToolbarButtons.contains(button) },
            set: { isVisible in
                var updatedButtons = sharedState.visibleToolbarButtons

                if isVisible {
                    updatedButtons.insert(button)
                } else {
                    updatedButtons.remove(button)
                }

                sharedState.visibleToolbarButtons = updatedButtons
            }
        )
    }

    private func metadataFieldVisibilityBinding(for field: InspectorMetadataField) -> Binding<Bool> {
        Binding(
            get: { sharedState.visibleInspectorMetadataFields.contains(field) },
            set: { isVisible in
                var updatedFields = sharedState.visibleInspectorMetadataFields

                if isVisible {
                    updatedFields.insert(field)
                } else if updatedFields.count > 1 {
                    updatedFields.remove(field)
                }

                sharedState.visibleInspectorMetadataFields = updatedFields
            }
        )
    }

    private func isLastVisibleColumn(_ column: MiddleListColumn) -> Bool {
        sharedState.visibleMiddleListColumns.contains(column)
            && sharedState.visibleMiddleListColumns.count == 1
    }

    private func isLastVisibleMetadataField(_ field: InspectorMetadataField) -> Bool {
        sharedState.visibleInspectorMetadataFields.contains(field)
            && sharedState.visibleInspectorMetadataFields.count == 1
    }
}


private struct GeneralSettingsTab: View {
    @Binding var showWelcomeScreenOnLaunch: Bool
    @Binding var warnBeforeDiscardingInspectorEdits: Bool
    @Binding var isMuseAmpSupportEnabled: Bool
    @ObservedObject var updateController: SparkleUpdateController
    let onShowWelcomeScreen: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("General Settings")
                        .font(.title3.weight(.semibold))

                    Text(String(localized: "Control launch behavior, editing protection, software updates, and compatibility features."))
                        .foregroundStyle(.secondary)
                }

                VStack(alignment: .leading, spacing: 20) {
                    MacSettingsSection(title: "Startup") {
                        MacSettingsRow(
                            title: "Show Welcome Screen on Launch",
                            detail: "Show the guided introduction the next time AudioMator opens.",
                            systemImage: "sparkles.rectangle.stack"
                        ) {
                            Toggle("Show Welcome Screen on Launch", isOn: $showWelcomeScreenOnLaunch)
                                .labelsHidden()
                                .toggleStyle(.switch)
                                .controlSize(.small)
                                .accessibilityLabel("Show Welcome Screen on Launch")
                        }

                        MacSettingsDivider()

                        MacSettingsRow(
                            title: "Welcome Screen",
                            systemImage: "play.rectangle"
                        ) {
                            Button(action: onShowWelcomeScreen) {
                                Text("Show Now")
                            }
                            .controlSize(.small)
                        }
                    }

                    MacSettingsSection(title: "Editing") {
                        MacSettingsRow(
                            title: "Warn Before Discarding Inspector Edits",
                            detail: "Ask for confirmation before unsaved inspector changes are thrown away.",
                            systemImage: "exclamationmark.triangle"
                        ) {
                            Toggle(
                                "Warn Before Discarding Inspector Edits",
                                isOn: $warnBeforeDiscardingInspectorEdits
                            )
                            .labelsHidden()
                            .toggleStyle(.switch)
                            .controlSize(.small)
                            .accessibilityLabel("Warn Before Discarding Inspector Edits")
                        }
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        MacSettingsSection(title: String(localized: "Updates")) {
                            MacSettingsRow(
                                title: String(localized: "Automatically Check for Updates"),
                                detail: String(localized: "Periodically check GitHub Releases for signed updates in the background."),
                                systemImage: "arrow.clockwise.circle",
                                isEnabled: updateController.supportsAutomaticUpdates
                            ) {
                                Toggle(
                                    String(localized: "Automatically Check for Updates"),
                                    isOn: automaticallyChecksForUpdatesBinding
                                )
                                .labelsHidden()
                                .toggleStyle(.switch)
                                .controlSize(.small)
                                .disabled(!updateController.supportsAutomaticUpdates)
                                .accessibilityLabel(String(localized: "Automatically Check for Updates"))
                            }

                            MacSettingsDivider()

                            MacSettingsRow(
                                title: String(localized: "Automatically Download Updates"),
                                detail: String(localized: "Download signed updates in the background and install them when AudioMator quits."),
                                systemImage: "arrow.down.circle",
                                isEnabled: updateController.canConfigureAutomaticDownloads
                            ) {
                                Toggle(
                                    String(localized: "Automatically Download Updates"),
                                    isOn: automaticallyDownloadsUpdatesBinding
                                )
                                .labelsHidden()
                                .toggleStyle(.switch)
                                .controlSize(.small)
                                .disabled(!updateController.canConfigureAutomaticDownloads)
                                .accessibilityLabel(String(localized: "Automatically Download Updates"))
                            }
                        }

                        if !updateController.supportsAutomaticUpdates {
                            Text(String(localized: "Automatic updates are available in packaged release builds."))
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                                .padding(.horizontal, 4)
                        }
                    }

                    MacSettingsSection(title: "Integrations") {
                        MacSettingsRow(
                            title: "MuseAmp Compatibility",
                            detail: "Enable MuseAmp ID actions in track list context menus.",
                            systemImage: "music.note.list",
                            info: MacSettingsInfo(
                                title: String(localized: "About MuseAmp Compatibility"),
                                message: String(localized: "MuseAmp ID generation is provided for compatibility with MuseAmp."),
                                linkTitle: String(localized: "View MuseAmp on GitHub"),
                                linkURL: URL(string: "https://github.com/Lakr233/MuseAmp"),
                                disclaimer: String(localized: "AudioMator is an independent project and is not affiliated with, endorsed by, sponsored by, or otherwise associated with MuseAmp or its developers."),
                                credit: String(localized: "Full credit for the original application, architecture, and core design belongs to the upstream project and its original contributors.")
                            )
                        ) {
                            Toggle("MuseAmp Compatibility", isOn: $isMuseAmpSupportEnabled)
                                .labelsHidden()
                                .toggleStyle(.switch)
                                .controlSize(.small)
                                .accessibilityLabel("Enable MuseAmp Compatibility")
                        }
                    }
                }
            }
            .padding(20)
            .padding(.bottom, 28)
            .frame(maxWidth: 760, alignment: .topLeading)
            .frame(maxWidth: .infinity, alignment: .topLeading)
        }
        .audiomatorScrollEdgeEffect(.soft, for: .vertical)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var automaticallyChecksForUpdatesBinding: Binding<Bool> {
        Binding(
            get: { updateController.automaticallyChecksForUpdates },
            set: { updateController.setAutomaticallyChecksForUpdates($0) }
        )
    }

    private var automaticallyDownloadsUpdatesBinding: Binding<Bool> {
        Binding(
            get: { updateController.automaticallyDownloadsUpdates },
            set: { updateController.setAutomaticallyDownloadsUpdates($0) }
        )
    }
}

private struct MacSettingsInfo {
    let title: String
    let message: String
    let linkTitle: String?
    let linkURL: URL?
    let disclaimer: String?
    let credit: String?
}

private struct MacSettingsRow<Accessory: View>: View {
    let title: String
    let detail: String?
    let systemImage: String
    let info: MacSettingsInfo?
    let isEnabled: Bool
    @ViewBuilder let accessory: Accessory
    @State private var isInfoPresented: Bool = false

    init(
        title: String,
        detail: String? = nil,
        systemImage: String,
        info: MacSettingsInfo? = nil,
        isEnabled: Bool = true,
        @ViewBuilder accessory: () -> Accessory
    ) {
        self.title = title
        self.detail = detail
        self.systemImage = systemImage
        self.info = info
        self.isEnabled = isEnabled
        self.accessory = accessory()
    }

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            Image(systemName: systemImage)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(.secondary)
                .frame(width: 26, height: 26)
                .opacity(isEnabled ? 1 : 0.5)

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 5) {
                    Text(title)
                        .font(.body)
                        .lineLimit(2)
                        .minimumScaleFactor(0.85)

                    if let info {
                        Button {
                            isInfoPresented.toggle()
                        } label: {
                            Image(systemName: "info.circle")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(.secondary)
                                .frame(width: 18, height: 18)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .help(info.title)
                        .accessibilityLabel(info.title)
                        .popover(isPresented: $isInfoPresented, arrowEdge: .bottom) {
                            VStack(alignment: .leading, spacing: 10) {
                                Label(info.title, systemImage: "info.circle.fill")
                                    .font(.headline)

                                Text(info.message)
                                    .font(.callout)
                                    .foregroundStyle(.secondary)
                                    .fixedSize(horizontal: false, vertical: true)

                                if let linkTitle = info.linkTitle, let linkURL = info.linkURL {
                                    Link(linkTitle, destination: linkURL)
                                        .font(.callout)
                                }

                                if info.disclaimer != nil || info.credit != nil {
                                    Divider()
                                }

                                if let disclaimer = info.disclaimer {
                                    Text(disclaimer)
                                        .font(.callout)
                                        .fixedSize(horizontal: false, vertical: true)
                                }

                                if let credit = info.credit {
                                    Text(credit)
                                        .font(.footnote)
                                        .foregroundStyle(.secondary)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                            }
                            .padding(16)
                            .frame(width: 320, alignment: .leading)
                        }
                    }
                }

                if let detail {
                    Text(detail)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .opacity(isEnabled ? 1 : 0.5)

            Spacer(minLength: 24)

            accessory
        }
        .padding(.horizontal, 18)
        .padding(.vertical, detail == nil ? 10 : 8)
        .frame(minHeight: detail == nil ? 40 : 52)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct MacSettingsDivider: View {
    var body: some View {
        Divider()
            .padding(.leading, 56)
            .padding(.trailing, 18)
            .overlay(Color(nsColor: .audiomatorSeparator).opacity(0.28))
    }
}

private struct InterfaceSettingsTab: View {
    @ObservedObject var sharedState: SharedState
    let toolbarButtonVisibilityBinding: (ToolbarButtonOption) -> Binding<Bool>
    let columnVisibilityBinding: (MiddleListColumn) -> Binding<Bool>
    let isLastVisibleColumn: (MiddleListColumn) -> Bool
    let metadataFieldVisibilityBinding: (InspectorMetadataField) -> Binding<Bool>
    let isLastVisibleMetadataField: (InspectorMetadataField) -> Bool

    private let optionGridColumns: [GridItem] = [
        GridItem(.flexible(minimum: 220), alignment: .leading),
        GridItem(.flexible(minimum: 220), alignment: .leading)
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                toolbarSection

                Divider()

                columnsSection

                Divider()

                inspectorSection
            }
            .padding(20)
            .padding(.bottom, 28)
            .frame(maxWidth: 760, alignment: .topLeading)
            .frame(maxWidth: .infinity, alignment: .topLeading)
        }
        .audiomatorScrollEdgeEffect(.soft, for: .vertical)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var toolbarSection: some View {
        VStack(alignment: .leading, spacing: 18) {
            settingsSectionHeader(
                title: "Toolbar Buttons",
                detail: "Choose which actions appear in the main window toolbar."
            )

            MacSettingsSection(title: nil) {
                ForEach(ToolbarButtonOption.allCases) { button in
                    MacSettingsRow(
                        title: button.displayName,
                        detail: button.settingsDescription,
                        systemImage: button.systemImage
                    ) {
                        Toggle(button.displayName, isOn: toolbarButtonVisibilityBinding(button))
                            .labelsHidden()
                            .toggleStyle(.switch)
                            .controlSize(.small)
                            .accessibilityLabel(button.displayName)
                    }

                    if button != ToolbarButtonOption.allCases.last {
                        MacSettingsDivider()
                    }
                }
            }

            Button("Restore Toolbar") {
                sharedState.visibleToolbarButtons = Set(ToolbarButtonOption.defaultVisibleButtons)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var columnsSection: some View {
        VStack(alignment: .leading, spacing: 18) {
            settingsSectionHeader(
                title: "Middle List Columns",
                detail: "Choose which columns appear in the main track list."
            )

            LazyVGrid(columns: optionGridColumns, alignment: .leading, spacing: 12) {
                ForEach(MiddleListColumn.allCases) { column in
                    Toggle(column.displayName, isOn: columnVisibilityBinding(column))
                        .disabled(isLastVisibleColumn(column))
                }
            }

            Button("Restore List Columns") {
                sharedState.visibleMiddleListColumns = Set(MiddleListColumn.defaultVisibleColumns)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var inspectorSection: some View {
        VStack(alignment: .leading, spacing: 18) {
            settingsSectionHeader(
                title: "Inspector Metadata Fields",
                detail: "Choose which metadata fields appear in the right inspector."
            )

            LazyVGrid(columns: optionGridColumns, alignment: .leading, spacing: 12) {
                ForEach(InspectorMetadataField.configurableFields) { field in
                    Toggle(field.displayName, isOn: metadataFieldVisibilityBinding(field))
                        .disabled(isLastVisibleMetadataField(field))
                }
            }

            Button("Restore Inspector Metadata Fields") {
                sharedState.visibleInspectorMetadataFields = Set(InspectorMetadataField.defaultVisibleFields)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func settingsSectionHeader(title: LocalizedStringKey, detail: LocalizedStringKey) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.title3.weight(.semibold))

            Text(detail)
                .foregroundStyle(.secondary)
        }
    }
}

private struct SaveIssueLogSettingsTab: View {
    @ObservedObject var store: SaveIssueLogStore

    private static let entryDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .medium
        return formatter
    }()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Save Logs")
                        .font(.title3.weight(.semibold))

                    Text("Review recent save warnings and failures shown by the save status HUD.")
                        .foregroundStyle(.secondary)
                }

                HStack(spacing: 12) {
                    Button("Copy All") {
                        copyEntriesToPasteboard()
                    }
                    .disabled(store.entries.isEmpty)

                    Button("Clear Logs", role: .destructive) {
                        _ = store.clear()
                    }
                    .disabled(store.entries.isEmpty)
                }

                if let clearError = store.lastClearErrorMessage {
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundStyle(.red)
                        Text(clearError)
                            .font(.callout)
                            .foregroundStyle(.red)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                MacSettingsSection(title: nil) {
                    if store.entries.isEmpty {
                        emptyState
                    } else {
                        VStack(alignment: .leading, spacing: 0) {
                            ForEach(Array(store.entries.enumerated()), id: \.element.id) { index, entry in
                                SaveIssueLogEntryRow(entry: entry)

                                if index < store.entries.count - 1 {
                                    MacSettingsDivider()
                                }
                            }
                        }
                    }
                }
            }
            .padding(20)
            .padding(.bottom, 28)
            .frame(maxWidth: 760, alignment: .topLeading)
            .frame(maxWidth: .infinity, alignment: .topLeading)
        }
        .audiomatorScrollEdgeEffect(.soft, for: .vertical)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var emptyState: some View {
        HStack(alignment: .center, spacing: 12) {
            Image(systemName: "checkmark.circle")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(.secondary)
                .frame(width: 26, height: 26)

            VStack(alignment: .leading, spacing: 3) {
                Text("No save issues logged")
                    .font(.body)

                Text("Warnings and failures are recorded here after they appear during save.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func copyEntriesToPasteboard() {
        let text = store.entries.map { renderEntryForCopy($0) }.joined(separator: "\n\n")

        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
    }

    private func renderEntryForCopy(_ entry: SaveIssueLogEntry) -> String {
        let issueLines = entry.issues.flatMap { issue in
            issue.messages.map { message in
                "- \(issue.fileName): \(message)"
            }
        }

        return ([
            "\(entry.title) (\(entry.severity.displayName))",
            Self.entryDateFormatter.string(from: entry.date),
            entry.summary
        ] + issueLines).joined(separator: "\n")
    }
}

private struct SaveIssueLogEntryRow: View {
    let entry: SaveIssueLogEntry

    private static let entryDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter
    }()

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Label(entry.title, systemImage: entry.severity.systemImage)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(entry.severity.tint)

                Spacer(minLength: 12)

                Text(Self.entryDateFormatter.string(from: entry.date))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Text(entry.summary)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .lineLimit(4)
                .fixedSize(horizontal: false, vertical: true)

            VStack(alignment: .leading, spacing: 6) {
                ForEach(entry.issues) { issue in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(issue.fileName)
                            .font(.caption.weight(.semibold))

                        ForEach(issue.messages, id: \.self) { message in
                            Text(message)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private extension SaveIssueLogEntry.Severity {
    var displayName: String {
        switch self {
        case .warning:
            return "Warning"
        case .failure:
            return "Failure"
        }
    }

    var systemImage: String {
        switch self {
        case .warning:
            return "exclamationmark.triangle.fill"
        case .failure:
            return "xmark.circle.fill"
        }
    }

    var tint: Color {
        switch self {
        case .warning:
            return .orange
        case .failure:
            return .red
        }
    }
}

private struct AboutSettingsTab: View {
    let aboutDescription: String
    let updateController: SparkleUpdateController

    @State private var isAcknowledgementsPresented: Bool = false
    @State private var isPrivacyPresented: Bool = false
    @State private var isReleaseNotesPresented: Bool = false

    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 28)

            AppIdentityView {
                Text(aboutDescription)
                    .font(.headline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: 560, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)

                Link(destination: URL(string: "mailto:\(audioMatorSupportEmail)")!) {
                    Label(audioMatorSupportEmail, systemImage: "envelope")
                        .font(.headline)
                }
            }
            .frame(maxWidth: 820, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .center)
            .offset(y: -36)

            Spacer()

            HStack {
                Spacer()

                CheckForUpdatesButton(updateController: updateController)
                    .controlSize(.large)

                Button("Release Notes…") {
                    isReleaseNotesPresented = true
                }
                .controlSize(.large)

                Button("Acknowledgements…") {
                    isAcknowledgementsPresented = true
                }
                .controlSize(.large)

                Button("Privacy…") {
                    isPrivacyPresented = true
                }
                .controlSize(.large)
            }
        }
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .sheet(isPresented: $isAcknowledgementsPresented) {
            AcknowledgementsSheet()
        }
        .sheet(isPresented: $isPrivacyPresented) {
            PrivacySheet()
        }
        .sheet(isPresented: $isReleaseNotesPresented) {
            ReleaseNotesSheet()
        }
    }
}


private struct AcknowledgementsSheet: View {
    @Environment(\.dismiss) private var dismiss

    @State private var selectedLicense: SelectedLicense?

    private let acknowledgementEntries: [(title: String, details: [String])] = [
        (
            title: "Apple iTunes Search API",
            details: [
                "Service documentation: https://developer.apple.com/library/archive/documentation/AudioVideo/Conceptual/iTuneSearchAPI/",
                "AudioMator uses the public iTunes Search API to search Apple catalog metadata, inspect album/track results, and prepare selected tag values for local audio files.",
                "AudioMator can also use iTunes lookup results to find and download album artwork candidates from Apple artwork CDN endpoints."
            ]
        ),
        (
            title: "MusicBrainz",
            details: [
                "Service: https://musicbrainz.org/",
                "AudioMator uses MusicBrainz for optional metadata search, release/recording lookup, relationship lookup, and tag-assist workflows."
            ]
        ),
        (
            title: "LRCLIB",
            details: [
                "Service: https://lrclib.net/",
                "AudioMator uses LRCLIB for optional synced-lyrics search and preview."
            ]
        ),
        (
            title: "MuseAmp Compatibility",
            details: [
                "Project: https://github.com/Lakr233/MuseAmp",
                "MuseAmp ID generation is provided for compatibility with MuseAmp. AudioMator is an independent project and is not affiliated with, endorsed by, or sponsored by MuseAmp or its developers."
            ]
        ),
        (
            title: "iTunes-Artwork-Finder by bendodson",
            details: [
                "Project: https://github.com/bendodson/itunes-artwork-finder",
                "AudioMator's artwork implementation is fully rewritten in Swift, but the original artwork lookup method and approach were based on the ideas from this project."
            ]
        ),
        (
            title: "GitHub Releases",
            details: [
                "Project releases: https://github.com/ChrisLloydME/AudioMator/releases",
                "Packaged releases use Sparkle to fetch a signed appcast and update ZIP from GitHub Releases when you check for updates manually or enable automatic updates in Settings → General.",
                "Standalone release notes are loaded from the GitHub Releases API, and builds without Sparkle release configuration open GitHub Releases in your default browser."
            ]
        )
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 8) {
                Text("Acknowledgements")
                    .font(.title2.weight(.semibold))

                Text("AudioMator is free software. The licenses for the app and its bundled dependencies are listed below.")
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 24)
            .padding(.top, 24)
            .padding(.bottom, 18)

            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    if let applicationEntry = applicationLicenseEntry {
                        licenseEntry(applicationEntry)
                    }

                    Divider()

                    VStack(alignment: .leading, spacing: 16) {
                        Text("Third-Party Licenses")
                            .font(.headline)

                        ForEach(thirdPartyLicenseEntries) { entry in
                            licenseEntry(entry)

                            if entry.id != thirdPartyLicenseEntries.last?.id {
                                Divider()
                            }
                        }
                    }

                    Divider()

                    VStack(alignment: .leading, spacing: 16) {
                        Text("Services & Inspirations")
                            .font(.headline)

                        ForEach(acknowledgementEntries, id: \.title) { item in
                            VStack(alignment: .leading, spacing: 6) {
                                Text(item.title)
                                    .font(.headline)

                                ForEach(item.details, id: \.self) { detail in
                                    Text(detail)
                                        .foregroundStyle(.secondary)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                            }
                        }
                    }

                    Text("Full license texts are also included in the app bundle.")
                        .font(.footnote)
                        .foregroundStyle(.tertiary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 24)
                .padding(.bottom, 24)
            }
            .audiomatorSafeAreaBar(edge: .bottom, spacing: 0) {
                HStack {
                    Spacer()

                    Button("Done") {
                        dismiss()
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 24)
                .padding(.top, 12)
                .padding(.bottom, 20)
            }
            .audiomatorScrollEdgeEffect(.soft, for: .vertical)
        }
        .frame(width: 640, height: 560)
        .sheet(item: $selectedLicense) { selection in
            LicenseTextSheet(selection: selection)
        }
    }

    private var applicationLicenseEntry: LicenseDisclosure.Entry? {
        LicenseDisclosure.entry(for: .audioMator)
    }

    private var thirdPartyLicenseEntries: [LicenseDisclosure.Entry] {
        LicenseDisclosure.allEntries.filter { $0.id != .audioMator }
    }

    private func licenseEntry(_ entry: LicenseDisclosure.Entry) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(entry.title)
                    .font(.headline)

                if let version = entry.version {
                    Text("Version \(version)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }

            Text(entry.copyright)
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Text(entry.summary)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 14) {
                if let projectURL = entry.projectURL {
                    Link("Website", destination: projectURL)
                }

                if let sourceURL = entry.sourceURL {
                    Link("Source Code", destination: sourceURL)
                }

                ForEach(entry.documents) { document in
                    Button(document.title) {
                        selectedLicense = SelectedLicense(entry: entry, document: document)
                    }
                    .buttonStyle(.link)
                }
            }
            .font(.subheadline)
        }
    }
}

private struct SelectedLicense: Identifiable {
    let entry: LicenseDisclosure.Entry
    let document: LicenseDisclosure.Document

    var id: String {
        "\(entry.id.rawValue).\(document.id)"
    }
}

private struct LicenseTextSheet: View {
    let selection: SelectedLicense

    @Environment(\.dismiss) private var dismiss

    private var licenseText: String? {
        LicenseDisclosure.loadText(for: selection.document)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 6) {
                Text(selection.entry.title)
                    .font(.title2.weight(.semibold))

                Text(selection.document.title)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 24)
            .padding(.top, 24)
            .padding(.bottom, 18)

            ScrollView {
                Group {
                    if let licenseText {
                        Text(verbatim: licenseText)
                            .font(.system(.body, design: .monospaced))
                            .textSelection(.enabled)
                    } else {
                        Text(String(localized: "The license text couldn’t be loaded."))
                            .foregroundStyle(.secondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 24)
                .padding(.bottom, 24)
            }
            .audiomatorSafeAreaBar(edge: .bottom, spacing: 0) {
                HStack {
                    Spacer()

                    Button("Done") {
                        dismiss()
                    }
                    .keyboardShortcut(.defaultAction)
                }
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 24)
                .padding(.top, 12)
                .padding(.bottom, 20)
            }
            .audiomatorScrollEdgeEffect(.soft, for: .vertical)
        }
        .frame(width: 720, height: 560)
    }
}

private struct PrivacySheet: View {
    @Environment(\.dismiss) private var dismiss

    private var sections: [(title: String, details: [String])] {
        let overview = (
            title: "Overview",
            details: [
                "AudioMator's local metadata reading and writing runs on your Mac.",
                "Your music files themselves are not uploaded."
            ]
        )
        let services = NetworkServiceDisclosure.allDisclosures.map { disclosure in
            (
                title: disclosure.title,
                details: [
                    disclosure.hostLabel,
                    disclosure.sentDataSummary,
                    "Purpose: \(disclosure.purpose)"
                ]
            )
        }
        return [overview] + services
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 8) {
                Text("Privacy")
                    .font(.title2.weight(.semibold))

                Text("Network activity only happens when optional online features are used.")
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 24)
            .padding(.top, 24)
            .padding(.bottom, 18)

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    ForEach(sections, id: \.title) { section in
                        VStack(alignment: .leading, spacing: 6) {
                            Text(section.title)
                                .font(.headline)

                            ForEach(section.details, id: \.self) { detail in
                                Text(detail)
                                    .foregroundStyle(.secondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 24)
                .padding(.bottom, 24)
            }
            .audiomatorSafeAreaBar(edge: .bottom, spacing: 0) {
                HStack {
                    Spacer()

                    Button("Done") {
                        dismiss()
                    }
                    .keyboardShortcut(.defaultAction)
                }
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 24)
                .padding(.top, 12)
                .padding(.bottom, 20)
            }
            .audiomatorScrollEdgeEffect(.soft, for: .vertical)
        }
        .frame(width: 580, height: 500)
    }
}

private struct ReleaseNotesSheet: View {
    @Environment(\.dismiss) private var dismiss

    @State private var loadState: LoadState = .loading

    private let client = GitHubReleaseNotesClient()

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 8) {
                Text("Release Notes")
                    .font(.title2.weight(.semibold))

                Text("Recent published changes for AudioMator.")
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 24)
            .padding(.top, 24)
            .padding(.bottom, 18)

            content
                .audiomatorSafeAreaBar(edge: .bottom, spacing: 0) {
                    HStack {
                        Spacer()

                        Button("Done") {
                            dismiss()
                        }
                        .keyboardShortcut(.defaultAction)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, 24)
                    .padding(.top, 12)
                    .padding(.bottom, 20)
                }
                .audiomatorScrollEdgeEffect(.soft, for: .vertical)
        }
        .frame(width: 640, height: 430)
        .task {
            await loadReleaseNotes()
        }
    }

    @ViewBuilder
    private var content: some View {
        switch loadState {
        case .loading:
            VStack(spacing: 16) {
                ProgressView()
                Text("Loading release notes…")
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

        case .failed(let message):
            ContentUnavailableView(
                String(localized: "Release Notes Couldn’t Be Loaded"),
                systemImage: "exclamationmark.triangle",
                description: Text(message)
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)

        case .loaded(let releases):
            if releases.isEmpty {
                ContentUnavailableView(
                    "No Release Notes",
                    systemImage: "doc.text",
                    description: Text("No public releases are available yet.")
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 20) {
                        ForEach(releases) { release in
                            ReleaseNoteCard(release: release)
                        }
                    }
                    .padding(20)
                    .padding(.bottom, 64)
                    .frame(maxWidth: .infinity, alignment: .topLeading)
                }
                .audiomatorScrollEdgeEffect(.soft, for: .vertical)
            }
        }
    }

    private func loadReleaseNotes() async {
        await MainActor.run {
            loadState = .loading
        }

        do {
            let releases = try await client.fetchReleases()
            await MainActor.run {
                loadState = .loaded(releases)
            }
        } catch {
            await MainActor.run {
                loadState = .failed(error.localizedDescription)
            }
        }
    }

    private enum LoadState {
        case loading
        case loaded([GitHubReleaseNote])
        case failed(String)
    }
}

private struct ReleaseNoteCard: View {
    let release: GitHubReleaseNote

    private static let publishedDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter
    }()

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text(release.displayTitle)
                    .font(.title3.weight(.semibold))

                Text(release.tagName)
                    .font(.subheadline)
                    .monospaced()
                    .foregroundStyle(.secondary)

                if release.isPrerelease {
                    Text("Pre-release")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(.quaternary, in: Capsule())
                }

                Spacer()

                if let publishedAt = release.publishedAt {
                    Text(Self.publishedDateFormatter.string(from: publishedAt))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }

            ReleaseMarkdownText(markdown: release.body ?? "")
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(nsColor: .audiomatorControlBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

private struct ReleaseMarkdownText: View {
    let markdown: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(Array(renderedBlocks.enumerated()), id: \.offset) { _, block in
                switch block {
                case .spacer:
                    Color.clear
                        .frame(height: 4)

                case .heading(let level, let text):
                    inlineText(text)
                        .font(headingFont(for: level))
                        .padding(.top, level == 1 ? 4 : 2)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .fixedSize(horizontal: false, vertical: true)

                case .bullet(let indentLevel, let text):
                    HStack(alignment: .top, spacing: 8) {
                        Text("•")
                            .foregroundStyle(.secondary)

                        inlineText(text)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.leading, CGFloat(indentLevel) * 18)

                case .paragraph(let indentLevel, let text):
                    inlineText(text)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.leading, CGFloat(indentLevel) * 18)
                }
            }
        }
        .textSelection(.enabled)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var renderedBlocks: [ReleaseMarkdownBlock] {
        ReleaseMarkdownBlock.parse(markdown)
    }

    private func headingFont(for level: Int) -> Font {
        switch level {
        case 1:
            return .title3.weight(.semibold)
        case 2:
            return .headline.weight(.semibold)
        default:
            return .body.weight(.semibold)
        }
    }

    private func inlineText(_ text: String) -> Text {
        let source = text.isEmpty ? "No release notes provided." : text

        if let attributed = try? AttributedString(
            markdown: source,
            options: AttributedString.MarkdownParsingOptions(
                interpretedSyntax: .inlineOnlyPreservingWhitespace
            )
        ) {
            return Text(attributed)
        }

        return Text(verbatim: source)
    }
}

struct SettingsView_Previews: PreviewProvider {
    static var previews: some View {
        SettingsView(
            viewModel: AudioViewModel(),
            sharedState: SharedState(),
            saveIssueLogStore: SaveIssueLogStore(),
            updateController: SparkleUpdateController()
        )
    }
}
