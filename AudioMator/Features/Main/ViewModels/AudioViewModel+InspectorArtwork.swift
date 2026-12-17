import Foundation

extension AudioViewModel {
    func refreshInspectorArtworkPreview() {
        inspectorArtworkPreview.update(inspectorArtworkSource)
    }

    private var inspectorArtworkSource: InspectorArtworkSource? {
        let action: ArtworkEditAction
        let original: AudioFile?
        if selectedAudioIDs.count == 1 {
            guard let id = selectedAudioIDs.first else { return nil }
            action = edit?.artworkEditAction ?? .unchanged
            original = inspectorEditSourceFilesByID[id]
        } else {
            guard !selectedAudioIDs.isEmpty, let multiEdit else { return nil }
            action = multiEdit.artworkEditAction
            if case .shared(let id) = multiEdit.initialArtworkState {
                original = inspectorEditSourceFilesByID[id]
            } else {
                original = nil
            }
        }

        switch action {
        case .unchanged:
            guard let original, original.artworkSummary != nil else { return nil }
            return InspectorArtworkSource(id: original.snapshotID) {
                try? TagLibAudioMetadataPipeline.readArtwork(for: original)
            }
        case .replace(let artwork):
            return InspectorArtworkSource(id: artwork.id, data: artwork.data)
        case .remove:
            return nil
        }
    }
}
