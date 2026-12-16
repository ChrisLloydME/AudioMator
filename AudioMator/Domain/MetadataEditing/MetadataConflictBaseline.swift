import Foundation
import TagLibAudioMetadata

/// Exact supported values, cardinality, roles and artwork from the same read as
/// the editable fields. The optional package token also guards audio continuity.
struct MetadataConflictBaseline: Hashable, Sendable {
    let values: RawMetadataValueMap
    let yearText: String
    let structured: StructuredMetadata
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
        structured = snapshot.structured
        mp4EditorFields = Dictionary(uniqueKeysWithValues: snapshot.editableMP4Fields.map {
            (MetadataEditorDraftKey.native($0.atomKey), $0)
        })
        audioContentIdentity = snapshot.audioContentIdentity
    }
}
