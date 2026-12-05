import SwiftUI

struct AudioMatorHelpView: View {
    static let windowID = "audiomator-help"
    static let title: LocalizedStringKey = "AudioMator Help"

    private let copyEmailTitle = String(localized: "Copy Email Address")
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var copyConfirmationID: UUID?
    @State private var copyError: String?

    var body: some View {
        AppIdentityView {
            Text(String(localized: "Email me with questions or feedback about AudioMator."))
                .font(.headline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 4) {
                    Text(verbatim: audioMatorSupportEmail)
                        .font(.body)
                        .foregroundStyle(.secondary)
                        .textSelection(.enabled)

                    Button(action: copyEmailAddress) {
                        Image(systemName: copyConfirmationID == nil ? "doc.on.doc" : "checkmark")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(.secondary)
                            .contentTransition(.symbolEffect(.replace))
                            .animation(reduceMotion ? nil : .default, value: copyConfirmationID != nil)
                            .frame(width: 24, height: 24)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.borderless)
                    .accessibilityLabel(copyEmailTitle)
                    .help(copyEmailTitle)
                }

                if let copyError {
                    Text(copyError)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(32)
        .frame(minWidth: 580, minHeight: 240)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .task(id: copyConfirmationID) {
            guard copyConfirmationID != nil else { return }
            try? await Task.sleep(for: .milliseconds(1500))
            guard !Task.isCancelled else { return }
            copyConfirmationID = nil
        }
    }

    private func copyEmailAddress() {
        guard MacPasteboard.copy(audioMatorSupportEmail) else {
            let message = String(localized: "Couldn’t copy the email address.")
            copyConfirmationID = nil
            copyError = message
            AccessibilityNotification.Announcement(message).post()
            return
        }

        copyError = nil
        copyConfirmationID = UUID()
        AccessibilityNotification.Announcement(String(localized: "Email address copied.")).post()
    }
}

struct HelpCommands: Commands {
    @Environment(\.openWindow) private var openWindow

    var body: some Commands {
        CommandGroup(replacing: .help) {
            Button {
                openWindow(id: AudioMatorHelpView.windowID)
            } label: {
                Label(AudioMatorHelpView.title, systemImage: "lightbulb")
                    .labelStyle(.titleAndIcon)
            }

            Button {
                openWindow(id: MetadataFieldGuideView.windowID)
            } label: {
                Label("Metadata Field Guide", systemImage: "text.book.closed")
                    .labelStyle(.titleAndIcon)
            }
        }
    }
}
