import Foundation

@MainActor
struct AppTerminationGuard {
    let mutations: FileMutationCoordinator
    let isBusy: () -> Bool
    let hasUnsavedChanges: () -> Bool

    func permitsTermination(
        confirmDiscard: () -> Bool,
        showBusyNotice: () -> Void
    ) -> Bool {
        guard !isBusy(), mutations.beginTerminationIfIdle() else {
            showBusyNotice()
            return false
        }

        if hasUnsavedChanges(), !confirmDiscard() {
            mutations.cancelTermination()
            return false
        }
        // The modal confirmation run loop can allow model work to start.
        guard !isBusy() else {
            mutations.cancelTermination()
            showBusyNotice()
            return false
        }
        return true
    }
}
