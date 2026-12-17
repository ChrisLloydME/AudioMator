import AppKit
import XCTest
@testable import AudioMator

nonisolated final class TestHostIsolationTests: XCTestCase {
    func testHostFlagCannotEnableIsolationInReleaseAndCustomDebugRunnerIsRecognized() {
        XCTAssertFalse(AudioMatorTestHost.shouldEnable(environment: ["AUDIOMATOR_TEST_HOST": "1"], isDebugBuild: false))
        XCTAssertFalse(AudioMatorTestHost.shouldEnable(environment: ["XCTestConfigurationFilePath": "/tmp/test"], isDebugBuild: false))
        XCTAssertTrue(AudioMatorTestHost.shouldEnable(environment: ["XCTestConfigurationFilePath": "/tmp/test"], isDebugBuild: true))
        XCTAssertFalse(AudioMatorTestHost.shouldEnable(environment: [:], isDebugBuild: true))
    }

    @MainActor
    func testActualAppHostUsesIsolatedStoresAndPresentationPreferences() throws {
        let host = try XCTUnwrap(AudioMatorTestHost.launchedViewModel)
        XCTAssertNotNil(AudioMatorTestHost.launchedSharedState)
        XCTAssertTrue(host.watchedFolders.isEmpty)
        XCTAssertTrue(host.fileAccessGrants.isEmpty)
        XCTAssertTrue(host.saveIssueLogStore.entries.isEmpty)
        XCTAssertTrue(host.conflictPolicyDefaults === AudioMatorTestHost.preferences)
        XCTAssertFalse(host.conflictPolicyDefaults === UserDefaults.standard)
        let original = UserDefaults.standard.object(forKey: settingsSelectedTabDefaultsKey) as? String
        AudioMatorTestHost.preferences.set("test-isolated-value", forKey: settingsSelectedTabDefaultsKey)
        defer { AudioMatorTestHost.preferences.removeObject(forKey: settingsSelectedTabDefaultsKey) }
        XCTAssertEqual(UserDefaults.standard.object(forKey: settingsSelectedTabDefaultsKey) as? String, original)
    }

    @MainActor
    func testSchemeEnablesIsolatedHostAndFactoryHasNoRestoredState() {
        XCTAssertTrue(AudioMatorTestHost.isEnabled, "Run app-hosted tests using the AudioMator scheme's Test action")
        let viewModel = AudioViewModelTestFactory.make(metadataPipeline: TagLibAudioMetadataPipeline())
        XCTAssertTrue(viewModel.watchedFolders.isEmpty)
        XCTAssertTrue(viewModel.fileAccessGrants.isEmpty)
        XCTAssertTrue(viewModel.saveIssueLogStore.entries.isEmpty)
        XCTAssertFalse(viewModel.conflictPolicyDefaults === UserDefaults.standard)

        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let fixture = AudioFileTestFactory.make(url: root.appendingPathComponent("fixture.mp3"))
        let otherURL = root.appendingPathComponent("other/fixture.mp3")
        XCTAssertNotNil(viewModel.ensureMutationDirectoryAccess(for: [fixture.url]))

        let fixtureViewModel = AudioViewModelTestFactory.make(
            metadataPipeline: TagLibAudioMetadataPipeline(),
            writableFixtures: [fixture]
        )
        XCTAssertNil(fixtureViewModel.ensureMutationDirectoryAccess(for: [fixture.url]))
        XCTAssertNotNil(fixtureViewModel.ensureMutationDirectoryAccess(for: [otherURL]))
    }

    @MainActor
    func testAppExposesSingleMainWindowWithoutNewWindowCommand() throws {
        XCTAssertEqual(AudioMatorApp.mainWindowID, "main-window")

        let appSourceURL = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("AudioMator/App/AudioMatorApp.swift")
        let source = try String(contentsOf: appSourceURL, encoding: .utf8)
        XCTAssertFalse(source.contains("WindowGroup"), "AudioMator must declare a single main Window scene")
        XCTAssertTrue(source.contains("Window(\"AudioMator\", id: Self.mainWindowID)"))
        XCTAssertTrue(source.contains("CommandGroup(replacing: .newItem)"))

        if let mainMenu = NSApplication.shared.mainMenu {
            func allItems(in menu: NSMenu) -> [NSMenuItem] {
                menu.items.flatMap { item in
                    [item] + (item.submenu.map(allItems(in:)) ?? [])
                }
            }
            let newWindowItems = allItems(in: mainMenu).filter { item in
                item.action == #selector(NSDocumentController.newDocument(_:))
                    || (item.keyEquivalent.lowercased() == "n" && item.keyEquivalentModifierMask.contains(.command) && !item.keyEquivalentModifierMask.contains(.shift) && !item.keyEquivalentModifierMask.contains(.option))
            }
            XCTAssertTrue(
                newWindowItems.isEmpty,
                "Single-window app must not expose a File → New Window / ⌘N command: \(newWindowItems.map(\.title))"
            )
        }
    }
}
