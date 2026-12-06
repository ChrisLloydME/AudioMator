import SwiftUI

struct CheckForUpdatesButton: View {
    @ObservedObject var updateController: SparkleUpdateController

    var body: some View {
        Button(action: updateController.checkForUpdates) {
            Label("Check for Updates…", systemImage: "arrow.down.circle")
        }
        .disabled(!updateController.canCheckForUpdates)
    }
}
