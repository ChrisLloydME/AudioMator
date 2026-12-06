import Foundation

@MainActor
struct AppTerminationGuard {
    let mutations: FileMutationCoordinator
    let isBusy: () -> Bool
    let hasUnsavedChanges: () -> Bool

    func permitsTermination(
        confirmDiscard: () -> Bool,
        showBusyNotice: () -> Void
    ) async -> Bool {
        guard !isBusy(), await mutations.beginTerminationIfIdle() else {
            showBusyNotice()
            return false
        }

        // The actor hop and the confirmation run loop can allow model work to start.
        guard !isBusy() else {
            await mutations.cancelTermination()
            showBusyNotice()
            return false
        }
        if hasUnsavedChanges(), !confirmDiscard() {
            await mutations.cancelTermination()
            return false
        }
        guard !isBusy() else {
            await mutations.cancelTermination()
            showBusyNotice()
            return false
        }
        return true
    }
}
