import AppKit
import Combine
import Sparkle

@MainActor
final class SparkleUpdateController: ObservableObject {
    @Published private(set) var canCheckForUpdates = false

    private static let releasesURL = URL(string: "https://github.com/ChrisLloydME/AudioMator/releases")!
    private var updaterController: SPUStandardUpdaterController?

    init() {
        guard !AudioMatorTestHost.isEnabled else { return }

        guard let feed = Bundle.main.object(forInfoDictionaryKey: "SUFeedURL") as? String,
              let url = URL(string: feed),
              url.scheme?.lowercased() == "https",
              let host = url.host, !host.isEmpty,
              let publicKey = Bundle.main.object(forInfoDictionaryKey: "SUPublicEDKey") as? String,
              Data(base64Encoded: publicKey)?.count == 32 else {
            // Local builds without release configuration can still reach GitHub Releases.
            canCheckForUpdates = true
            return
        }

        let controller = SPUStandardUpdaterController(
            startingUpdater: true,
            updaterDelegate: nil,
            userDriverDelegate: nil
        )
        updaterController = controller
        controller.updater.publisher(for: \.canCheckForUpdates)
            .assign(to: &$canCheckForUpdates)
    }

    func checkForUpdates() {
        guard canCheckForUpdates else { return }

        if let updaterController {
            updaterController.checkForUpdates(nil)
        } else {
            NSWorkspace.shared.open(Self.releasesURL)
        }
    }
}
