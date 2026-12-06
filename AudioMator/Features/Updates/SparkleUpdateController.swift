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

        guard Self.hasValidConfiguration(
            feed: Bundle.main.object(forInfoDictionaryKey: "SUFeedURL") as? String,
            publicKey: Bundle.main.object(forInfoDictionaryKey: "SUPublicEDKey") as? String
        ) else {
            // Local builds without release configuration can still reach GitHub Releases.
            canCheckForUpdates = true
            return
        }

        let controller = SPUStandardUpdaterController(
            startingUpdater: false,
            updaterDelegate: nil,
            userDriverDelegate: nil
        )
        do {
            try controller.updater.start()
            updaterController = controller
            controller.updater.publisher(for: \.canCheckForUpdates)
                .assign(to: &$canCheckForUpdates)
        } catch {
            canCheckForUpdates = true
        }
    }

    static func hasValidConfiguration(feed: String?, publicKey: String?) -> Bool {
        guard let feed, let url = URL(string: feed),
              url.scheme?.lowercased() == "https",
              let host = url.host, !host.isEmpty,
              url.user == nil, url.password == nil, url.fragment == nil,
              let publicKey else { return false }
        return Data(base64Encoded: publicKey)?.count == 32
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
