import SwiftUI

struct AppInfoCommands: Commands {
    let updateController: SparkleUpdateController

    @Environment(\.openSettings) private var openSettings

    var body: some Commands {
        CommandGroup(replacing: .appInfo) {
            Button {
                AudioMatorTestHost.preferences.set(AppSettingsTab.about.rawValue, forKey: settingsSelectedTabDefaultsKey)
                openSettings()
            } label: {
                Label("About AudioMator", systemImage: "info.circle")
            }
        }

        CommandGroup(after: .appInfo) {
            CheckForUpdatesButton(updateController: updateController)
        }
    }
}
