import AppKit

class AppDelegate: NSObject, NSApplicationDelegate {
    private let hasLaunchedKey = "hasLaunchedBefore"
    var terminationGuard: AppTerminationGuard?
    var bypassesTerminationGuard = AudioMatorTestHost.isEnabled
    private var isConfirmingTermination = false

    func applicationDidFinishLaunching(_ notification: Notification) {
        guard !AudioMatorTestHost.isEnabled else { return }
        let launchedBefore = UserDefaults.standard.bool(forKey: hasLaunchedKey)

        if !launchedBefore {
            NSApplication.shared.windows.first?.center()
            UserDefaults.standard.set(true, forKey: hasLaunchedKey)
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        resolveTermination(
            confirmDiscard: { self.confirmDiscardOnQuit(in: sender) },
            showBusyNotice: { self.showBusyOnQuit(in: sender) }
        )
    }

    func resolveTermination(
        confirmDiscard: () -> Bool,
        showBusyNotice: () -> Void
    ) -> NSApplication.TerminateReply {
        guard !bypassesTerminationGuard, let terminationGuard else { return .terminateNow }
        guard !isConfirmingTermination else { return .terminateCancel }
        isConfirmingTermination = true
        defer { isConfirmingTermination = false }

        let permitsTermination = terminationGuard.permitsTermination(
            confirmDiscard: confirmDiscard,
            showBusyNotice: showBusyNotice
        )
        return permitsTermination ? .terminateNow : .terminateCancel
    }

    static func activateForTerminationAlertIfNeeded(
        isActive: Bool,
        activate: () -> Void
    ) {
        guard !isActive else { return }
        activate()
    }

    private func confirmDiscardOnQuit(in application: NSApplication) -> Bool {
        Self.activateForTerminationAlertIfNeeded(isActive: application.isActive) {
            application.activate()
        }
        let alert = NSAlert()
        alert.messageText = String(localized: "Quit with unsaved edits?")
        alert.informativeText = String(localized: "Save your edits before quitting, or discard them and quit.")
        let keepEditing = alert.addButton(withTitle: String(localized: "Keep Editing"))
        keepEditing.keyEquivalent = "\r"
        let discard = alert.addButton(withTitle: String(localized: "Discard and Quit"))
        discard.hasDestructiveAction = true
        return alert.runModal() == .alertSecondButtonReturn
    }

    private func showBusyOnQuit(in application: NSApplication) {
        Self.activateForTerminationAlertIfNeeded(isActive: application.isActive) {
            application.activate()
        }
        let alert = NSAlert()
        alert.messageText = String(localized: "File operation in progress")
        alert.informativeText = String(localized: "Wait for the file operation to finish, then try quitting or installing the update again.")
        alert.addButton(withTitle: String(localized: "OK"))
        alert.runModal()
    }
}
