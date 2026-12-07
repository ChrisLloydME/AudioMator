import AppKit
import Combine
import Sparkle

@MainActor
protocol SparkleUpdaterDriving: AnyObject {
    var canCheckForUpdatesPublisher: AnyPublisher<Bool, Never> { get }
    var automaticallyChecksForUpdatesPublisher: AnyPublisher<Bool, Never> { get }
    var allowsAutomaticUpdatesPublisher: AnyPublisher<Bool, Never> { get }
    var automaticallyDownloadsUpdatesPublisher: AnyPublisher<Bool, Never> { get }
    var allowsAutomaticUpdates: Bool { get }
    func setAutomaticallyChecksForUpdates(_ enabled: Bool)
    func setAutomaticallyDownloadsUpdates(_ enabled: Bool)
    func checkForUpdates()
}

@MainActor
private final class StandardSparkleUpdaterDriver: SparkleUpdaterDriving {
    private let controller: SPUStandardUpdaterController

    init(controller: SPUStandardUpdaterController) {
        self.controller = controller
    }

    var canCheckForUpdatesPublisher: AnyPublisher<Bool, Never> {
        controller.updater.publisher(for: \.canCheckForUpdates).eraseToAnyPublisher()
    }

    var automaticallyChecksForUpdatesPublisher: AnyPublisher<Bool, Never> {
        controller.updater.publisher(for: \.automaticallyChecksForUpdates).eraseToAnyPublisher()
    }

    var allowsAutomaticUpdatesPublisher: AnyPublisher<Bool, Never> {
        controller.updater.publisher(for: \.allowsAutomaticUpdates).eraseToAnyPublisher()
    }

    var automaticallyDownloadsUpdatesPublisher: AnyPublisher<Bool, Never> {
        controller.updater.publisher(for: \.automaticallyDownloadsUpdates).eraseToAnyPublisher()
    }

    var allowsAutomaticUpdates: Bool {
        controller.updater.allowsAutomaticUpdates
    }

    func setAutomaticallyChecksForUpdates(_ enabled: Bool) {
        controller.updater.automaticallyChecksForUpdates = enabled
    }

    func setAutomaticallyDownloadsUpdates(_ enabled: Bool) {
        controller.updater.automaticallyDownloadsUpdates = enabled
    }

    func checkForUpdates() {
        controller.checkForUpdates(nil)
    }
}

@MainActor
final class SparkleUpdateController: ObservableObject {
    @Published private(set) var canCheckForUpdates = false
    @Published private(set) var supportsAutomaticUpdates = false
    @Published private(set) var automaticallyChecksForUpdates = false
    @Published private(set) var allowsAutomaticUpdates = false
    @Published private(set) var automaticallyDownloadsUpdates = false

    private static let releasesURL = URL(string: "https://github.com/ChrisLloydME/AudioMator/releases")!
    private let driver: (any SparkleUpdaterDriving)?

    convenience init() {
        guard !AudioMatorTestHost.isEnabled else {
            self.init(driver: nil, fallbackCanCheckForUpdates: false)
            return
        }

        guard Self.hasValidConfiguration(
            feed: Bundle.main.object(forInfoDictionaryKey: "SUFeedURL") as? String,
            publicKey: Bundle.main.object(forInfoDictionaryKey: "SUPublicEDKey") as? String
        ) else {
            // Local builds without release configuration can still reach GitHub Releases.
            self.init(driver: nil, fallbackCanCheckForUpdates: true)
            return
        }

        let controller = SPUStandardUpdaterController(
            startingUpdater: false,
            updaterDelegate: nil,
            userDriverDelegate: nil
        )
        do {
            try controller.updater.start()
            self.init(
                driver: StandardSparkleUpdaterDriver(controller: controller),
                fallbackCanCheckForUpdates: false
            )
        } catch {
            self.init(driver: nil, fallbackCanCheckForUpdates: true)
        }
    }

    init(driver: (any SparkleUpdaterDriving)?, fallbackCanCheckForUpdates: Bool = false) {
        self.driver = driver
        guard let driver else {
            canCheckForUpdates = fallbackCanCheckForUpdates
            return
        }

        supportsAutomaticUpdates = true
        driver.canCheckForUpdatesPublisher
            .assign(to: &$canCheckForUpdates)
        driver.automaticallyChecksForUpdatesPublisher
            .assign(to: &$automaticallyChecksForUpdates)
        driver.allowsAutomaticUpdatesPublisher
            .assign(to: &$allowsAutomaticUpdates)
        driver.automaticallyDownloadsUpdatesPublisher
            .assign(to: &$automaticallyDownloadsUpdates)
    }

    var canConfigureAutomaticDownloads: Bool {
        supportsAutomaticUpdates && allowsAutomaticUpdates
    }

    static func hasValidConfiguration(feed: String?, publicKey: String?) -> Bool {
        guard let feed, let url = URL(string: feed),
              url.scheme?.lowercased() == "https",
              let host = url.host, !host.isEmpty,
              url.user == nil, url.password == nil, url.fragment == nil,
              let publicKey else { return false }
        return Data(base64Encoded: publicKey)?.count == 32
    }

    func setAutomaticallyChecksForUpdates(_ enabled: Bool) {
        guard let driver else { return }
        driver.setAutomaticallyChecksForUpdates(enabled)
    }

    func setAutomaticallyDownloadsUpdates(_ enabled: Bool) {
        guard let driver, driver.allowsAutomaticUpdates else { return }
        driver.setAutomaticallyDownloadsUpdates(enabled)
    }

    func checkForUpdates() {
        guard canCheckForUpdates else { return }

        if let driver {
            driver.checkForUpdates()
        } else {
            NSWorkspace.shared.open(Self.releasesURL)
        }
    }
}
