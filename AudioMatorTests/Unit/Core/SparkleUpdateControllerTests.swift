import Combine
import Foundation
import XCTest
@testable import AudioMator

@MainActor
private final class FakeSparkleUpdaterDriver: SparkleUpdaterDriving {
    private let canCheckSubject: CurrentValueSubject<Bool, Never>
    private let autoChecksSubject: CurrentValueSubject<Bool, Never>
    private let allowsAutoSubject: CurrentValueSubject<Bool, Never>
    private let autoDownloadsSubject: CurrentValueSubject<Bool, Never>

    private var storedAutoDownloads = false
    private(set) var setAutoChecksCallCount = 0
    private(set) var setAutoDownloadsCallCount = 0
    private(set) var checkForUpdatesCallCount = 0

    init(
        canCheckForUpdates: Bool = true,
        automaticallyChecksForUpdates: Bool = false,
        automaticallyDownloadsUpdates: Bool = false
    ) {
        self.storedAutoDownloads = automaticallyDownloadsUpdates
        self.canCheckSubject = CurrentValueSubject(canCheckForUpdates)
        self.autoChecksSubject = CurrentValueSubject(automaticallyChecksForUpdates)
        self.allowsAutoSubject = CurrentValueSubject(automaticallyChecksForUpdates)
        self.autoDownloadsSubject = CurrentValueSubject(automaticallyChecksForUpdates && automaticallyDownloadsUpdates)
    }

    var canCheckForUpdatesPublisher: AnyPublisher<Bool, Never> {
        canCheckSubject.eraseToAnyPublisher()
    }

    var automaticallyChecksForUpdatesPublisher: AnyPublisher<Bool, Never> {
        autoChecksSubject.eraseToAnyPublisher()
    }

    var allowsAutomaticUpdatesPublisher: AnyPublisher<Bool, Never> {
        allowsAutoSubject.eraseToAnyPublisher()
    }

    var automaticallyDownloadsUpdatesPublisher: AnyPublisher<Bool, Never> {
        autoDownloadsSubject.eraseToAnyPublisher()
    }

    var allowsAutomaticUpdates: Bool {
        allowsAutoSubject.value
    }

    func setCanCheckForUpdates(_ value: Bool) {
        canCheckSubject.send(value)
    }

    func setAutomaticallyChecksForUpdates(_ enabled: Bool) {
        setAutoChecksCallCount += 1
        autoChecksSubject.send(enabled)
        allowsAutoSubject.send(enabled)
        autoDownloadsSubject.send(enabled && storedAutoDownloads)
    }

    func setAutomaticallyDownloadsUpdates(_ enabled: Bool) {
        setAutoDownloadsCallCount += 1
        guard allowsAutomaticUpdates else { return }
        storedAutoDownloads = enabled
        autoDownloadsSubject.send(enabled)
    }

    func checkForUpdates() {
        checkForUpdatesCallCount += 1
    }
}

nonisolated final class SparkleUpdateControllerTests: XCTestCase {
    @MainActor
    func testPackagedConfigurationRequiresHTTPSAndAnEd25519PublicKey() {
        let validFeed = "https://github.com/ChrisLloydME/AudioMator/releases/latest/download/appcast.xml"
        let validKey = Data(repeating: 1, count: 32).base64EncodedString()
        XCTAssertTrue(SparkleUpdateController.hasValidConfiguration(feed: validFeed, publicKey: validKey))
        XCTAssertFalse(SparkleUpdateController.hasValidConfiguration(feed: "http://example.com/", publicKey: validKey))
        XCTAssertFalse(SparkleUpdateController.hasValidConfiguration(feed: "https://user@example.com/", publicKey: validKey))
        XCTAssertFalse(SparkleUpdateController.hasValidConfiguration(feed: nil, publicKey: validKey))
        XCTAssertFalse(SparkleUpdateController.hasValidConfiguration(feed: validFeed, publicKey: nil))
        XCTAssertFalse(SparkleUpdateController.hasValidConfiguration(feed: validFeed, publicKey: "YQ=="))
    }

    @MainActor
    func testAppHostedTestDoesNotEnableTheUpdater() {
        XCTAssertTrue(AudioMatorTestHost.isEnabled)
        let controller = SparkleUpdateController()
        XCTAssertFalse(controller.canCheckForUpdates)
        XCTAssertFalse(controller.supportsAutomaticUpdates)
        XCTAssertFalse(controller.automaticallyChecksForUpdates)
        XCTAssertFalse(controller.allowsAutomaticUpdates)
        XCTAssertFalse(controller.canConfigureAutomaticDownloads)
        XCTAssertFalse(controller.automaticallyDownloadsUpdates)

        controller.setAutomaticallyChecksForUpdates(true)
        controller.setAutomaticallyDownloadsUpdates(true)
        XCTAssertFalse(controller.automaticallyChecksForUpdates)
        XCTAssertFalse(controller.automaticallyDownloadsUpdates)
    }

    @MainActor
    func testDriverBackedControllerPublishesAndGatesAutomaticUpdateSettings() {
        let driver = FakeSparkleUpdaterDriver()
        let controller = SparkleUpdateController(driver: driver)

        XCTAssertTrue(controller.canCheckForUpdates)
        XCTAssertTrue(controller.supportsAutomaticUpdates)
        XCTAssertFalse(controller.automaticallyChecksForUpdates)
        XCTAssertFalse(controller.allowsAutomaticUpdates)
        XCTAssertFalse(controller.canConfigureAutomaticDownloads)
        XCTAssertFalse(controller.automaticallyDownloadsUpdates)

        // Enabling automatic downloads while automatic checks are off is ignored.
        controller.setAutomaticallyDownloadsUpdates(true)
        XCTAssertEqual(driver.setAutoDownloadsCallCount, 0)
        XCTAssertFalse(controller.automaticallyDownloadsUpdates)

        // Enabling automatic checks makes automatic downloads configurable while leaving downloads off.
        controller.setAutomaticallyChecksForUpdates(true)
        XCTAssertTrue(controller.automaticallyChecksForUpdates)
        XCTAssertTrue(controller.allowsAutomaticUpdates)
        XCTAssertTrue(controller.canConfigureAutomaticDownloads)
        XCTAssertFalse(controller.automaticallyDownloadsUpdates)

        // Enabling automatic downloads persists once automatic checks are on.
        controller.setAutomaticallyDownloadsUpdates(true)
        XCTAssertEqual(driver.setAutoDownloadsCallCount, 1)
        XCTAssertTrue(controller.automaticallyDownloadsUpdates)

        // Disabling automatic checks turns off download availability and effective download state.
        controller.setAutomaticallyChecksForUpdates(false)
        XCTAssertFalse(controller.automaticallyChecksForUpdates)
        XCTAssertFalse(controller.allowsAutomaticUpdates)
        XCTAssertFalse(controller.canConfigureAutomaticDownloads)
        XCTAssertFalse(controller.automaticallyDownloadsUpdates)

        // Re-enabling automatic checks restores download availability and Sparkle's stored download preference.
        controller.setAutomaticallyChecksForUpdates(true)
        XCTAssertTrue(controller.canConfigureAutomaticDownloads)
        XCTAssertTrue(controller.automaticallyDownloadsUpdates)

        // Manual check forwarding obeys canCheckForUpdates.
        controller.checkForUpdates()
        XCTAssertEqual(driver.checkForUpdatesCallCount, 1)

        driver.setCanCheckForUpdates(false)
        XCTAssertFalse(controller.canCheckForUpdates)
        controller.checkForUpdates()
        XCTAssertEqual(driver.checkForUpdatesCallCount, 1)
    }

    @MainActor
    func testWelcomeSplashProgressAndSoftwareUpdatesPageContract() {
        XCTAssertEqual(WelcomeSplashProgress.currentVersion, 4)
        XCTAssertTrue(WelcomeSplashProgress.shouldPresent(hasCompleted: false, completedVersion: 4))
        XCTAssertTrue(WelcomeSplashProgress.shouldPresent(hasCompleted: true, completedVersion: 3))
        XCTAssertFalse(WelcomeSplashProgress.shouldPresent(hasCompleted: true, completedVersion: 4))

        XCTAssertEqual(WelcomeSplashPage.allCases.last, .softwareUpdates)
        XCTAssertEqual(WelcomeSplashPage.privacy.next, .softwareUpdates)
        XCTAssertNil(WelcomeSplashPage.softwareUpdates.next)
        XCTAssertEqual(WelcomeSplashPage.softwareUpdates.previous, .privacy)

        let updatesContent = WelcomeSplashPage.softwareUpdates.content
        XCTAssertFalse(updatesContent.title.isEmpty)
        XCTAssertFalse(updatesContent.subtitle.isEmpty)

        let privacyRows = WelcomeSplashPage.privacy.content.rows
        XCTAssertTrue(
            privacyRows.contains { $0.description.contains("opt-in automatic update") },
            "Expected Privacy & Network Access page to reflect opt-in automatic update checks"
        )
    }

    @MainActor
    func testWelcomeSplashLaunchPagesSeparateFirstInstallAndUpgrades() {
        // First-time install (or Settings reset) walks through the full Welcome flow.
        XCTAssertEqual(
            WelcomeSplashProgress.pagesToPresentOnLaunch(hasCompleted: false, completedVersion: 0),
            WelcomeSplashPage.allCases
        )
        XCTAssertEqual(
            WelcomeSplashProgress.pagesToPresentOnLaunch(hasCompleted: false, completedVersion: 3),
            WelcomeSplashPage.allCases
        )

        // Upgrading from v3 shows only the new Automatic Software Updates page.
        XCTAssertEqual(
            WelcomeSplashProgress.pagesToPresentOnLaunch(hasCompleted: true, completedVersion: 3),
            [.softwareUpdates]
        )

        // Upgrading from v2 shows the newly added File Access and Automatic Software Updates pages.
        XCTAssertEqual(
            WelcomeSplashProgress.pagesToPresentOnLaunch(hasCompleted: true, completedVersion: 2),
            [.fileAccess, .softwareUpdates]
        )

        // Pre-versioned v0/v1 completions still present the full updated Welcome flow.
        XCTAssertEqual(
            WelcomeSplashProgress.pagesToPresentOnLaunch(hasCompleted: true, completedVersion: 1),
            WelcomeSplashPage.allCases
        )
        XCTAssertEqual(
            WelcomeSplashProgress.pagesToPresentOnLaunch(hasCompleted: true, completedVersion: 0),
            WelcomeSplashPage.allCases
        )

        // Already on current version presents nothing on launch.
        XCTAssertEqual(
            WelcomeSplashProgress.pagesToPresentOnLaunch(hasCompleted: true, completedVersion: 4),
            []
        )
    }

    @MainActor
    func testWelcomeAutomaticUpdatesSelectionStagesAndAppliesPreferences() {
        // Default unconfigured controller: apply is a safe no-op.
        let unconfigured = SparkleUpdateController(driver: nil)
        var selection = WelcomeAutomaticUpdatesSelection(updateController: unconfigured)
        XCTAssertEqual(selection, WelcomeAutomaticUpdatesSelection(automaticallyChecksForUpdates: false, automaticallyDownloadsUpdates: false))
        XCTAssertFalse(selection.canConfigureAutomaticDownloads)

        // Enabling downloads while checks are off is ignored.
        selection.setAutomaticallyDownloadsUpdates(true)
        XCTAssertFalse(selection.effectiveAutomaticallyDownloadsUpdates)

        selection.setAutomaticallyChecksForUpdates(true)
        XCTAssertTrue(selection.canConfigureAutomaticDownloads)
        selection.setAutomaticallyDownloadsUpdates(true)
        XCTAssertTrue(selection.effectiveAutomaticallyDownloadsUpdates)
        selection.apply(to: unconfigured)
        XCTAssertFalse(unconfigured.automaticallyChecksForUpdates)
        XCTAssertFalse(unconfigured.automaticallyDownloadsUpdates)

        // Disabling checks clears the staged download preference.
        selection.setAutomaticallyChecksForUpdates(false)
        XCTAssertFalse(selection.canConfigureAutomaticDownloads)
        XCTAssertFalse(selection.effectiveAutomaticallyDownloadsUpdates)

        // Driver-backed controller: leaving defaults untouched performs zero writes.
        let driver = FakeSparkleUpdaterDriver()
        let controller = SparkleUpdateController(driver: driver)
        let unchangedSelection = WelcomeAutomaticUpdatesSelection(updateController: controller)
        unchangedSelection.apply(to: controller)
        XCTAssertEqual(driver.setAutoChecksCallCount, 0)
        XCTAssertEqual(driver.setAutoDownloadsCallCount, 0)

        // Opting in to both checks and downloads applies checks before downloads.
        var optInBoth = WelcomeAutomaticUpdatesSelection(updateController: controller)
        optInBoth.setAutomaticallyChecksForUpdates(true)
        optInBoth.setAutomaticallyDownloadsUpdates(true)
        optInBoth.apply(to: controller)
        XCTAssertTrue(controller.automaticallyChecksForUpdates)
        XCTAssertTrue(controller.automaticallyDownloadsUpdates)
        XCTAssertEqual(driver.setAutoChecksCallCount, 1)
        XCTAssertEqual(driver.setAutoDownloadsCallCount, 1)

        // Revisiting Welcome and turning checks off disables checks without redundant download writes.
        var turnOffChecks = WelcomeAutomaticUpdatesSelection(updateController: controller)
        XCTAssertTrue(turnOffChecks.automaticallyChecksForUpdates)
        XCTAssertTrue(turnOffChecks.effectiveAutomaticallyDownloadsUpdates)
        turnOffChecks.setAutomaticallyChecksForUpdates(false)
        turnOffChecks.apply(to: controller)
        XCTAssertFalse(controller.automaticallyChecksForUpdates)
        XCTAssertFalse(controller.automaticallyDownloadsUpdates)
        XCTAssertEqual(driver.setAutoChecksCallCount, 2)
        XCTAssertEqual(driver.setAutoDownloadsCallCount, 1)

        // Re-enabling checks only overrides Sparkle's previously stored download preference to match the UI.
        var checksOnly = WelcomeAutomaticUpdatesSelection(updateController: controller)
        XCTAssertFalse(checksOnly.automaticallyChecksForUpdates)
        XCTAssertFalse(checksOnly.effectiveAutomaticallyDownloadsUpdates)
        checksOnly.setAutomaticallyChecksForUpdates(true)
        checksOnly.apply(to: controller)
        XCTAssertTrue(controller.automaticallyChecksForUpdates)
        XCTAssertFalse(controller.automaticallyDownloadsUpdates)
        XCTAssertEqual(driver.setAutoChecksCallCount, 3)
        XCTAssertEqual(driver.setAutoDownloadsCallCount, 2)
    }
}
