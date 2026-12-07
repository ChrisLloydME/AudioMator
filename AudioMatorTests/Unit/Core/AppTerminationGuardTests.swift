import AppKit
import Foundation
import XCTest
@testable import AudioMator

nonisolated final class AppTerminationGuardTests: XCTestCase {
    @MainActor
    func testBusyModelCancelsWithoutAskingToDiscard() {
        let mutations = FileMutationCoordinator()
        let guardForQuit = AppTerminationGuard(
            mutations: mutations, isBusy: { true }, hasUnsavedChanges: { true }
        )
        var noticeShown = false
        let allowed = guardForQuit.permitsTermination(
            confirmDiscard: {
                XCTFail("Busy quit must preserve the draft")
                return true
            },
            showBusyNotice: { noticeShown = true }
        )
        XCTAssertFalse(allowed)
        XCTAssertTrue(noticeShown)
    }

    @MainActor
    func testCancellingDirtyQuitLeavesWritesAvailable() async throws {
        let mutations = FileMutationCoordinator()
        let guardForQuit = AppTerminationGuard(
            mutations: mutations, isBusy: { false }, hasUnsavedChanges: { true }
        )
        let allowed = guardForQuit.permitsTermination(
            confirmDiscard: { false }, showBusyNotice: { XCTFail("Unexpected busy notice") }
        )
        XCTAssertFalse(allowed)
        let value = try await mutations.withExclusiveAccess(to: []) { 42 }
        XCTAssertEqual(value, 42)
    }

    @MainActor
    func testConfirmedQuitPreventsNewMutations() async {
        let mutations = FileMutationCoordinator()
        let guardForQuit = AppTerminationGuard(
            mutations: mutations, isBusy: { false }, hasUnsavedChanges: { true }
        )
        let allowed = guardForQuit.permitsTermination(
            confirmDiscard: { true }, showBusyNotice: { XCTFail("Unexpected busy notice") }
        )
        XCTAssertTrue(allowed)
        do {
            _ = try await mutations.withExclusiveAccess(to: []) { 42 }
            XCTFail("A new write was admitted during quit")
        } catch {
            XCTAssertTrue(error is CancellationError)
        }
    }

    @MainActor
    func testCoordinatorRejectsQuitWhileAReservationIsActive() async throws {
        let mutations = FileMutationCoordinator()
        let (started, didStart) = AsyncStream<Void>.makeStream()
        let (release, allowFinish) = AsyncStream<Void>.makeStream()
        let write = Task {
            try await mutations.withExclusiveAccess(to: [URL(fileURLWithPath: "/tmp/quit-guard.mp3")]) {
                didStart.finish()
                for await _ in release {}
            }
        }
        for await _ in started {}
        let guardForQuit = AppTerminationGuard(
            mutations: mutations, isBusy: { false }, hasUnsavedChanges: { false }
        )
        var noticeShown = false
        let allowed = guardForQuit.permitsTermination(
            confirmDiscard: {
                XCTFail("Clean quit needs no confirmation")
                return true
            },
            showBusyNotice: { noticeShown = true }
        )
        allowFinish.finish()
        try await write.value
        XCTAssertFalse(allowed)
        XCTAssertTrue(noticeShown)
    }

    @MainActor
    func testTerminationAlertRequestsActivationOnlyWhenInactive() {
        var activationCount = 0
        AppDelegate.activateForTerminationAlertIfNeeded(isActive: true) {
            activationCount += 1
        }
        XCTAssertEqual(activationCount, 0)

        AppDelegate.activateForTerminationAlertIfNeeded(isActive: false) {
            activationCount += 1
        }
        XCTAssertEqual(activationCount, 1)

        let mutations = FileMutationCoordinator()
        let guardForQuit = AppTerminationGuard(
            mutations: mutations, isBusy: { false }, hasUnsavedChanges: { false }
        )
        let allowed = guardForQuit.permitsTermination(
            confirmDiscard: {
                XCTFail("Clean quit must not prompt or activate")
                return true
            },
            showBusyNotice: {
                XCTFail("Idle quit must not show busy notice or activate")
            }
        )
        XCTAssertTrue(allowed)
    }

    @MainActor
    func testMainQueueTerminationRepliesSynchronouslyWithoutTerminateLater() async {
        let mutations = FileMutationCoordinator()
        let delegate = AppDelegate()
        delegate.bypassesTerminationGuard = false
        delegate.terminationGuard = AppTerminationGuard(
            mutations: mutations,
            isBusy: { false },
            hasUnsavedChanges: { false }
        )

        let reply: NSApplication.TerminateReply = await withCheckedContinuation { continuation in
            DispatchQueue.main.async {
                MainActor.assumeIsolated {
                    continuation.resume(returning: delegate.applicationShouldTerminate(NSApplication.shared))
                }
            }
        }

        XCTAssertEqual(reply, .terminateNow)
        do {
            _ = try await mutations.withExclusiveAccess(to: []) { 1 }
            XCTFail("A new write was admitted after synchronous quit approval")
        } catch {
            XCTAssertTrue(error is CancellationError)
        }
    }

    @MainActor
    func testMainQueueReentrantAndCancelledTerminationReplySynchronously() async throws {
        let mutations = FileMutationCoordinator()
        let delegate = AppDelegate()
        delegate.bypassesTerminationGuard = false
        delegate.terminationGuard = AppTerminationGuard(
            mutations: mutations,
            isBusy: { false },
            hasUnsavedChanges: { true }
        )

        let result: (NSApplication.TerminateReply, NSApplication.TerminateReply) = await withCheckedContinuation { continuation in
            DispatchQueue.main.async {
                MainActor.assumeIsolated {
                    var nestedReply: NSApplication.TerminateReply = .terminateLater
                    let outerReply = delegate.resolveTermination(
                        confirmDiscard: {
                            nestedReply = delegate.resolveTermination(
                                confirmDiscard: {
                                    XCTFail("Reentrant quit must not prompt again")
                                    return true
                                },
                                showBusyNotice: {
                                    XCTFail("Reentrant quit must not show busy notice")
                                }
                            )
                            return false
                        },
                        showBusyNotice: {
                            XCTFail("Unexpected busy notice")
                        }
                    )
                    continuation.resume(returning: (outerReply, nestedReply))
                }
            }
        }

        XCTAssertEqual(result.0, .terminateCancel)
        XCTAssertEqual(result.1, .terminateCancel)
        let value = try await mutations.withExclusiveAccess(to: []) { 7 }
        XCTAssertEqual(value, 7)
    }

    @MainActor
    func testWelcomeWindowConfigurationAllowsApplicationTermination() {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 750, height: 700),
            styleMask: [.titled],
            backing: .buffered,
            defer: false
        )
        window.preventsApplicationTerminationWhenModal = true

        MacWelcomeSplashView.configureWindow(window)

        XCTAssertEqual(window.minSize, NSSize(width: 750, height: 700))
        XCTAssertEqual(window.maxSize, NSSize(width: 750, height: 700))
        XCTAssertFalse(window.preventsApplicationTerminationWhenModal)
    }
}
