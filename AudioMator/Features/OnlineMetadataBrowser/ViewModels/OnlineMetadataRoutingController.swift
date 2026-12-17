import Foundation

/// Routes the main-window Online Metadata entry point. Local seeding happens here, and the
/// window always opens or retargets to the provider picker without contacting any provider.
@MainActor
final class OnlineMetadataRoutingController {
    private let musicBrainzStore: MusicBrainzBrowserStore
    private let lrclibStore: LRCLIBLyricsBrowserStore
    private let activationStore: OnlineMetadataActivationStore

    init(
        musicBrainzStore: MusicBrainzBrowserStore,
        lrclibStore: LRCLIBLyricsBrowserStore,
        activationStore: OnlineMetadataActivationStore
    ) {
        self.musicBrainzStore = musicBrainzStore
        self.lrclibStore = lrclibStore
        self.activationStore = activationStore
    }

    /// Generic Online Metadata command: replace the local provider state and present the
    /// source picker. No provider client is invoked.
    func openGeneric(selectedFiles: [AudioFile], openWindow: () -> Void) {
        let seed = OnlineMetadataSearchSeedBuilder.musicBrainzSeed(from: selectedFiles)
        replaceLocalProviderState(selectedFiles: selectedFiles, musicBrainzSeed: seed)
        activationStore.publish(.showProviderPicker)
        openWindow()
    }

    /// A replacement command follows the AM-08 ownership policy explicitly: the MusicBrainz
    /// store cancels its search in `apply(seed:)`, and the LRCLIB store's N1 `seed(from:)`
    /// invalidates the session generation, cancels outstanding lookups and every write that
    /// has not crossed the admission boundary. No unrelated job is silently reseeded.
    private func replaceLocalProviderState(
        selectedFiles: [AudioFile],
        musicBrainzSeed: MusicBrainzSearchSeed?
    ) {
        // A replacement command clears prior published results before seeding the current
        // selection so a reused window cannot show a stale result set under new fields.
        musicBrainzStore.resetToDefault()
        musicBrainzStore.apply(seed: musicBrainzSeed)
        lrclibStore.seed(from: selectedFiles)
    }
}
