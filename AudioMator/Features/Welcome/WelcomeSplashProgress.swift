import Foundation

enum WelcomeSplashProgress {
    static let completionKey = "hasCompletedWelcomeSplash"
    static let completedVersionKey = "completedWelcomeSplashVersion"
    static let currentVersion = 4

    static func shouldPresent(hasCompleted: Bool, completedVersion: Int) -> Bool {
        !pagesToPresentOnLaunch(
            hasCompleted: hasCompleted,
            completedVersion: completedVersion
        ).isEmpty
    }

    static func pagesToPresentOnLaunch(
        hasCompleted: Bool,
        completedVersion: Int
    ) -> [WelcomeSplashPage] {
        guard hasCompleted else {
            return WelcomeSplashPage.allCases
        }

        guard completedVersion < currentVersion else {
            return []
        }

        switch completedVersion {
        case 3:
            return [.softwareUpdates]
        case 2:
            return [.fileAccess, .softwareUpdates]
        default:
            return WelcomeSplashPage.allCases
        }
    }
}

struct WelcomeAutomaticUpdatesSelection: Equatable {
    var automaticallyChecksForUpdates: Bool
    var automaticallyDownloadsUpdates: Bool

    init(
        automaticallyChecksForUpdates: Bool = false,
        automaticallyDownloadsUpdates: Bool = false
    ) {
        self.automaticallyChecksForUpdates = automaticallyChecksForUpdates
        self.automaticallyDownloadsUpdates = automaticallyChecksForUpdates && automaticallyDownloadsUpdates
    }

    init(updateController: SparkleUpdateController) {
        self.init(
            automaticallyChecksForUpdates: updateController.automaticallyChecksForUpdates,
            automaticallyDownloadsUpdates: updateController.automaticallyDownloadsUpdates
        )
    }

    var canConfigureAutomaticDownloads: Bool {
        automaticallyChecksForUpdates
    }

    var effectiveAutomaticallyDownloadsUpdates: Bool {
        automaticallyChecksForUpdates && automaticallyDownloadsUpdates
    }

    mutating func setAutomaticallyChecksForUpdates(_ enabled: Bool) {
        automaticallyChecksForUpdates = enabled
        if !enabled {
            automaticallyDownloadsUpdates = false
        }
    }

    mutating func setAutomaticallyDownloadsUpdates(_ enabled: Bool) {
        guard automaticallyChecksForUpdates else { return }
        automaticallyDownloadsUpdates = enabled
    }

    func apply(to updateController: SparkleUpdateController) {
        guard updateController.supportsAutomaticUpdates else { return }

        if automaticallyChecksForUpdates {
            if !updateController.automaticallyChecksForUpdates {
                updateController.setAutomaticallyChecksForUpdates(true)
            }
            if updateController.canConfigureAutomaticDownloads,
               updateController.automaticallyDownloadsUpdates != effectiveAutomaticallyDownloadsUpdates {
                updateController.setAutomaticallyDownloadsUpdates(effectiveAutomaticallyDownloadsUpdates)
            }
        } else if updateController.automaticallyChecksForUpdates {
            updateController.setAutomaticallyChecksForUpdates(false)
        }
    }
}
