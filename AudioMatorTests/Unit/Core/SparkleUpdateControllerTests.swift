import Foundation
import XCTest
@testable import AudioMator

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
        XCTAssertFalse(SparkleUpdateController().canCheckForUpdates)
    }
}
