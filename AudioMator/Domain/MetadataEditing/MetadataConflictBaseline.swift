import Foundation
import TagLibAudioMetadata

/// Exact supported values, cardinality, roles and artwork from the same read as
/// the editable fields. The optional package token also guards audio continuity.
struct MetadataConflictBaseline: Hashable, Sendable {
    let values: RawMetadataValueMap
    let yearText: String
    let structured: StructuredMetadata
    let artwork: [EmbeddedArtworkSummary]
    let id3PictureContents: [ArtworkContentSummary?]
    let asfPictureContents: [ArtworkContentSummary?]
    let mp4EditorFields: [String: MP4MetadataEditorField]
    private(set) var audioContentIdentity: MetadataAudioContentIdentity?

    nonisolated func bindingAudioContent(_ identity: MetadataAudioContentIdentity) -> Self {
        var baseline = self
        baseline.audioContentIdentity = identity
        return baseline
    }

    nonisolated var editorValues: RawMetadataValueMap {
        var result = values
        for (key, field) in mp4EditorFields {
            result[key] = MetadataEditorDraftKey.values(for: field)
        }
        if !mp4EditorFields.isEmpty {
            // Upstream TagLib projects both ©grp and F(GROUPING) under raw
            // GROUPING, and both ©day and F(DATE) under raw DATE. Derive
            // exact, case-preserving storage identities from the reviewed MP4
            // atoms so sibling fields and mixed-case variants stay distinct.
            result.removeValue(forKey: "GROUPING")
            result.removeValue(forKey: "DATE")
            for (storage, atomValues) in MetadataEditorDraftKey.mp4StorageValuesByKey(
                in: structured.mp4Atoms
            ) {
                result[storage.draftKey] = atomValues
            }
        }
        return result
    }

    nonisolated init(_ snapshot: MetadataSnapshot) {
        yearText = snapshot.basic.year
        values = snapshot.raw.properties.reduce(into: [:]) { result, entry in
            let key = entry.key.uppercased()
            guard !key.isEmpty else { return }
            result[key, default: []].append(contentsOf: entry.values.isEmpty ? [entry.value] : entry.values)
        }
        var metadata = snapshot.structured
        artwork = metadata.artwork.map {
            EmbeddedArtworkSummary(
                container: $0.container, pictureType: $0.pictureType, pictureTypeCode: $0.pictureTypeCode,
                mimeType: $0.mimeType, description: $0.description, content: ArtworkContentSummary($0.data)
            )
        }
        metadata.artwork = []

        // The native inspection projections can also contain copies of these images.
        var id3Pictures: [ArtworkContentSummary?] = []
        for index in metadata.id3v2Frames.indices where metadata.id3v2Frames[index].frameID == "APIC" {
            id3Pictures.append(metadata.id3v2Frames[index].data.map(ArtworkContentSummary.init))
            metadata.id3v2Frames[index].data = nil
        }
        id3PictureContents = id3Pictures

        var asfPictures: [ArtworkContentSummary?] = []
        for index in metadata.asfAttributes.indices where metadata.asfAttributes[index].key == "WM/Picture" {
            asfPictures.append(metadata.asfAttributes[index].data.map(ArtworkContentSummary.init))
            metadata.asfAttributes[index].data = nil
        }
        asfPictureContents = asfPictures
        structured = metadata
        mp4EditorFields = Dictionary(uniqueKeysWithValues: snapshot.editableMP4Fields.map {
            (MetadataEditorDraftKey.native($0.atomKey), $0)
        })
        audioContentIdentity = snapshot.audioContentIdentity
    }
}
