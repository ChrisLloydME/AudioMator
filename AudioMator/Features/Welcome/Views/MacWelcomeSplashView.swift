import SwiftUI

import AppKit

struct MacWelcomeSplashView: View {
    let pages: [WelcomeSplashPage]
    let onQuit: () -> Void
    let onContinue: () -> Void
    let onAuthorizeFileAccess: () -> FileAccessAuthorizationOutcome
    @ObservedObject var updateController: SparkleUpdateController

    @State private var currentPageIndex: Int = 0
    @State private var fileAccessGrantPath: String?
    @State private var fileAccessErrorMessage: String?
    @State private var automaticUpdatesSelection: WelcomeAutomaticUpdatesSelection

    init(
        pages: [WelcomeSplashPage] = WelcomeSplashPage.allCases,
        onQuit: @escaping () -> Void,
        onContinue: @escaping () -> Void,
        initialFileAccessGrantPath: String?,
        onAuthorizeFileAccess: @escaping () -> FileAccessAuthorizationOutcome,
        updateController: SparkleUpdateController
    ) {
        self.pages = pages.isEmpty ? WelcomeSplashPage.allCases : pages
        self.onQuit = onQuit
        self.onContinue = onContinue
        self.onAuthorizeFileAccess = onAuthorizeFileAccess
        self.updateController = updateController
        _fileAccessGrantPath = State(initialValue: initialFileAccessGrantPath)
        _automaticUpdatesSelection = State(
            initialValue: WelcomeAutomaticUpdatesSelection(updateController: updateController)
        )
    }

    private var currentPage: WelcomeSplashPage {
        pages[min(max(currentPageIndex, 0), pages.count - 1)]
    }

    private var hasPreviousPage: Bool {
        currentPageIndex > 0
    }

    private var hasNextPage: Bool {
        currentPageIndex + 1 < pages.count
    }

    private var isFullOnboardingFlow: Bool {
        pages.first == .welcome
    }

    var body: some View {
        ScrollView(.vertical) {
            MacWelcomeSplashPageView(
                content: currentPage.content,
                fileAccessErrorMessage: fileAccessErrorMessage,
                supportsAutomaticUpdates: updateController.supportsAutomaticUpdates,
                automaticUpdatesSelection: $automaticUpdatesSelection
            )
                .frame(maxWidth: .infinity, alignment: .topLeading)
                .padding(.horizontal, 30)
                .padding(.top, 12)
                .padding(.bottom, 24)
        }
        .scrollIndicators(.hidden)
        .audiomatorSafeAreaBar(edge: .top, spacing: 0, showsLegacyBackdrop: false) {
            Color.clear
                .frame(height: 18)
        }
        .audiomatorSafeAreaBar(edge: .bottom, spacing: 0) {
            MacWelcomeSplashButtonBar(
                currentPage: currentPage,
                hasPreviousPage: hasPreviousPage,
                hasNextPage: hasNextPage,
                isFullOnboardingFlow: isFullOnboardingFlow,
                onQuit: onQuit,
                onBack: retreat,
                onSkip: advance,
                onContinue: continueFromCurrentPage,
                hasFileAccessGrant: fileAccessGrantPath != nil
            )
            .padding(.horizontal, 30)
            .padding(.top, 14)
            .padding(.bottom, 30)
        }
        .audiomatorScrollEdgeEffect(.soft, for: .vertical)
        .frame(width: 750, height: 700)
        .background(MacWelcomeWindowConfigurator())
        .modifier(MacWelcomeAllowAppTerminationModifier())
    }

    static func configureWindow(_ window: NSWindow?) {
        guard let window else { return }
        window.minSize = NSSize(width: 750, height: 700)
        window.maxSize = NSSize(width: 750, height: 700)
        window.preventsApplicationTerminationWhenModal = false
    }

    private func advance() {
        if hasNextPage {
            currentPageIndex += 1
            return
        }

        if pages.contains(.softwareUpdates) {
            automaticUpdatesSelection.apply(to: updateController)
        }
        onContinue()
    }

    private func retreat() {
        guard hasPreviousPage else { return }
        currentPageIndex -= 1
    }

    private func continueFromCurrentPage() {
        guard currentPage == .fileAccess, fileAccessGrantPath == nil else {
            advance()
            return
        }

        switch onAuthorizeFileAccess() {
        case .authorized(let path):
            fileAccessGrantPath = path
            fileAccessErrorMessage = nil
            advance()
        case .cancelled:
            break
        case .failure(let message):
            fileAccessErrorMessage = message
        }
    }
}

private struct MacWelcomeSplashPageView: View {
    let content: WelcomeSplashPageContent
    let fileAccessErrorMessage: String?
    let supportsAutomaticUpdates: Bool
    @Binding var automaticUpdatesSelection: WelcomeAutomaticUpdatesSelection

    var body: some View {
        VStack(alignment: .leading, spacing: pageSpacing) {
            MacWelcomeSplashHeader(title: content.title, subtitle: content.subtitle)

            if content.page == .fileAccess {
                MacWelcomeFileAccessExplanation()
            } else if content.page == .softwareUpdates {
                MacWelcomeSoftwareUpdatesView(
                    supportsAutomaticUpdates: supportsAutomaticUpdates,
                    selection: $automaticUpdatesSelection
                )
            } else {
                GroupBox {
                    VStack(alignment: .leading, spacing: content.page == .features ? 23 : 24) {
                        ForEach(content.rows) { row in
                            MacWelcomeSplashRow(row: row)
                        }
                    }
                    .padding(.vertical, content.page == .features || content.page == .privacy ? 20 : 22)
                }
            }

            if content.page == .fileAccess, let fileAccessErrorMessage {
                Text(fileAccessErrorMessage)
                    .font(.callout)
                    .foregroundStyle(.red)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(.top, content.topPadding)
    }

    private var pageSpacing: CGFloat {
        switch content.page {
        case .welcome:
            return 28
        case .softwareUpdates:
            return 22
        default:
            return 26
        }
    }
}

private struct MacWelcomeSoftwareUpdatesView: View {
    let supportsAutomaticUpdates: Bool
    @Binding var selection: WelcomeAutomaticUpdatesSelection

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            GroupBox {
                VStack(alignment: .leading, spacing: 14) {
                    explanationRow(
                        symbol: "checkmark.shield",
                        title: String(localized: "How Sparkle updates work"),
                        description: String(
                            localized: "AudioMator uses Sparkle to check GitHub Releases for newer versions and verify Sparkle’s Ed25519 signatures on both the update feed and archive before extraction. Manual checks remain available anytime from the AudioMator menu or Settings."
                        )
                    )

                    Divider()
                        .padding(.leading, 44)

                    explanationRow(
                        symbol: "exclamationmark.shield",
                        title: String(localized: "Not Apple-notarized or Developer ID signed"),
                        description: String(
                            localized: "Because of personal financial constraints, AudioMator is not signed with an Apple Developer ID or notarized by Apple. Even though you have already bypassed Gatekeeper to see this screen, “signed” updates here refer only to Sparkle’s Ed25519 release signature—not Apple Developer code signing or Apple notarization."
                        )
                    )

                    Divider()
                        .padding(.leading, 44)

                    explanationRow(
                        symbol: "hand.raised",
                        title: String(localized: "Privacy & background connections"),
                        description: String(
                            localized: "Automatic updates are off by default so AudioMator stays offline until you opt in. If enabled, Sparkle periodically contacts GitHub Releases over HTTPS in the background—sending standard network request metadata such as your IP address and app request headers—and caches update archives locally until pruned. No audio files, tag metadata, credentials, or Sparkle system profile telemetry are sent."
                        )
                    )
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 16)
            }

            VStack(alignment: .leading, spacing: 8) {
                GroupBox {
                    VStack(alignment: .leading, spacing: 0) {
                        preferenceRow(
                            symbol: "arrow.clockwise.circle",
                            title: String(localized: "Automatically Check for Updates"),
                            detail: String(
                                localized: "Periodically check GitHub Releases for Sparkle-signed updates in the background."
                            ),
                            isEnabled: supportsAutomaticUpdates,
                            isOn: automaticallyChecksBinding
                        )

                        Divider()
                            .padding(.leading, 44)

                        preferenceRow(
                            symbol: "arrow.down.circle",
                            title: String(localized: "Automatically Download Updates"),
                            detail: String(
                                localized: "Download Sparkle-signed updates in the background and install them when AudioMator quits."
                            ),
                            isEnabled: canConfigureAutomaticDownloads,
                            isOn: automaticallyDownloadsBinding
                        )
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 6)
                }

                Text(
                    String(
                        localized: "Both options are off by default. You can change them anytime in Settings → General → Updates."
                    )
                )
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 4)
            }
        }
    }

    private var canConfigureAutomaticDownloads: Bool {
        supportsAutomaticUpdates && selection.canConfigureAutomaticDownloads
    }

    private var automaticallyChecksBinding: Binding<Bool> {
        Binding(
            get: { supportsAutomaticUpdates && selection.automaticallyChecksForUpdates },
            set: { selection.setAutomaticallyChecksForUpdates($0) }
        )
    }

    private var automaticallyDownloadsBinding: Binding<Bool> {
        Binding(
            get: { canConfigureAutomaticDownloads && selection.effectiveAutomaticallyDownloadsUpdates },
            set: { selection.setAutomaticallyDownloadsUpdates($0) }
        )
    }

    private func explanationRow(
        symbol: String,
        title: String,
        description: String
    ) -> some View {
        HStack(alignment: .top, spacing: 16) {
            Image(systemName: symbol)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(Color.accentColor)
                .frame(width: 28, height: 28)
                .padding(.top, 1)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 16, weight: .semibold))

                Text(description)
                    .font(.system(size: 14))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)
        }
    }

    private func preferenceRow(
        symbol: String,
        title: String,
        detail: String,
        isEnabled: Bool,
        isOn: Binding<Bool>
    ) -> some View {
        HStack(alignment: .center, spacing: 16) {
            Image(systemName: symbol)
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(isEnabled ? Color.accentColor : Color.secondary)
                .frame(width: 28, height: 28)
                .opacity(isEnabled ? 1 : 0.5)

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 15, weight: .semibold))

                Text(detail)
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .opacity(isEnabled ? 1 : 0.5)

            Spacer(minLength: 20)

            Toggle(title, isOn: isOn)
                .labelsHidden()
                .toggleStyle(.switch)
                .controlSize(.small)
                .disabled(!isEnabled)
                .accessibilityLabel(title)
                .accessibilityHint(detail)
        }
        .padding(.vertical, 10)
    }
}

private struct MacWelcomeFileAccessExplanation: View {
    var body: some View {
        GroupBox {
            VStack(alignment: .leading, spacing: 22) {
                explanationSection(
                    title: String(localized: "Why folder access is required")
                ) {
                    Text(
                        String(
                            localized: "Before saving, AudioMator checks that the file has not changed. It then writes the update to a temporary file in the same folder, replaces the original, and reloads the saved file."
                        )
                    )

                    Text(
                        String(
                            localized: "Because the temporary file must be created beside the original, macOS requires access to the containing folder. Permission for an individual audio file is not enough."
                        )
                    )
                }

                Divider()

                explanationSection(
                    title: String(localized: "Authorize now, or when needed")
                ) {
                    Text(
                        String(
                            localized: "If you authorize a folder now, AudioMator remembers that permission for later saves inside it. Authorizing does not save or change any file."
                        )
                    )

                    Text(
                        String(
                            localized: "You can skip this step. When a save needs access, AudioMator will ask for the exact containing folder."
                        )
                    )
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 22)
        }
    }

    private func explanationSection<Content: View>(
        title: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.system(size: 16, weight: .semibold))

            VStack(alignment: .leading, spacing: 10) {
                content()
            }
            .font(.system(size: 15))
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
        }
    }
}

private struct MacWelcomeSplashHeader: View {
    let title: String
    let subtitle: String

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if let image = MacApplication.appIconImage {
                Image(nsImage: image)
                    .resizable()
                    .interpolation(.high)
                    .scaledToFit()
                    .frame(width: 104, height: 104)
                    .padding(.top, 4)
            }

            VStack(alignment: .leading, spacing: 12) {
                Text(title)
                    .font(.system(size: 35, weight: .semibold))

                Text(subtitle)
                    .font(.system(size: 17))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

private struct MacWelcomeSplashRow: View {
    let row: WelcomeSplashRowContent

    var body: some View {
        HStack(alignment: .top, spacing: 18) {
            Image(systemName: row.symbol)
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(Color.accentColor)
                .frame(width: 30, height: 30)
                .padding(.top, 2)

            VStack(alignment: .leading, spacing: 6) {
                Text(row.title)
                    .font(.system(size: 18, weight: .semibold))

                Text(row.description)
                    .font(.system(size: 15))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)
        }
        .padding(.leading, 18)
    }
}

private struct MacWelcomeSplashButtonBar: View {
    let currentPage: WelcomeSplashPage
    let hasPreviousPage: Bool
    let hasNextPage: Bool
    let isFullOnboardingFlow: Bool
    let onQuit: () -> Void
    let onBack: () -> Void
    let onSkip: () -> Void
    let onContinue: () -> Void
    let hasFileAccessGrant: Bool

    var body: some View {
        HStack {
            if hasPreviousPage {
                Button("Back", action: onBack)
                    .buttonStyle(MacWelcomeGlassButtonStyle())
                    .keyboardShortcut(.cancelAction)
            } else {
                Button("Quit", action: onQuit)
                    .buttonStyle(MacWelcomeGlassButtonStyle())
                    .keyboardShortcut(.cancelAction)
            }

            Spacer()

            if currentPage == .fileAccess {
                Button("Not Now", action: onSkip)
                    .buttonStyle(MacWelcomeGlassButtonStyle())
            }

            Button(primaryButtonTitle, action: onContinue)
                .buttonStyle(MacWelcomeGlassButtonStyle(isProminent: true))
                .keyboardShortcut(.defaultAction)
        }
    }

    private var primaryButtonTitle: LocalizedStringKey {
        if !hasNextPage {
            return isFullOnboardingFlow ? "Get Started" : "Continue"
        }

        if currentPage == .fileAccess, !hasFileAccessGrant {
            return "Authorize Folder…"
        }

        return "Continue"
    }
}

private struct MacWelcomeGlassButtonStyle: ButtonStyle {
    var isProminent: Bool = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(isProminent ? Color.white : Color.primary.opacity(0.86))
            .frame(minWidth: 108)
            .padding(.horizontal, 22)
            .padding(.vertical, 12)
            .background(prominentFill(configuration: configuration))
            .audiomatorRegularGlassCapsule()
            .shadow(color: shadowColor(configuration: configuration), radius: 11, x: 0, y: 6)
            .scaleEffect(configuration.isPressed ? 0.985 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }

    @ViewBuilder
    private func prominentFill(configuration: Configuration) -> some View {
        if isProminent {
            Capsule(style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color.accentColor.opacity(configuration.isPressed ? 0.76 : 0.92),
                            Color.accentColor.opacity(configuration.isPressed ? 0.58 : 0.76)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
        } else {
            Color.clear
        }
    }

    private func shadowColor(configuration: Configuration) -> Color {
        isProminent
            ? Color.accentColor.opacity(configuration.isPressed ? 0.12 : 0.20)
            : Color.black.opacity(configuration.isPressed ? 0.03 : 0.07)
    }
}

private struct MacWelcomeAllowAppTerminationModifier: ViewModifier {
    @ViewBuilder
    func body(content: Content) -> some View {
        if #available(macOS 15.4, *) {
            content.presentationPreventsAppTermination(false)
        } else {
            content
        }
    }
}

private struct MacWelcomeWindowConfigurator: NSViewRepresentable {
    func makeNSView(context: Context) -> MacWelcomeWindowObserverView {
        MacWelcomeWindowObserverView()
    }

    func updateNSView(_ nsView: MacWelcomeWindowObserverView, context: Context) {
        DispatchQueue.main.async {
            MacWelcomeSplashView.configureWindow(nsView.window)
        }
    }
}

private final class MacWelcomeWindowObserverView: NSView {
    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        MacWelcomeSplashView.configureWindow(window)
    }
}
