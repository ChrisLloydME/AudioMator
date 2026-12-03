import Foundation
import TagLibAudioMetadata

struct MetadataEditorRow: Identifiable, Hashable {
    struct ID: Hashable {
        let key: String
        // Nil means this key can share a row across formats.
        var format: String? = nil
    }

    let id: ID
    let targetIDs: Set<AudioFile.ID>
    let value: String
    let isMixed: Bool
    let displayName: String
    var requiresInspectorForPair = false
    var isBlockedMixedCaseMP4Freeform = false

    var key: String { id.key }
    var storageKey: String { MetadataEditorDraftKey.storageKey(for: key) }
    var supportsTextUtilities: Bool {
        if MetadataEditorDraftKey.MP4StorageKey(draftKey: key) != nil {
            return !isBlockedMixedCaseMP4Freeform
        }
        return MetadataEditorDraftKey.atomKey(for: key) == nil
            && !(id.format == "mp4" && MetadataEditorDraftKey.mp4RawRule(for: key) != nil)
    }

    var displayValue: String {
        isMixed ? "Multiple Values" : value
    }
}

enum MetadataEditorDraftRows {
    // Only exact, compatible text keys may extend an existing row across
    // formats. An unknown or format-specific key needs an explicit Add Field
    // action to create it in a different format.
    private static let sharedTextKeys: Set<String> = [
        "ALBUM", "ALBUMARTIST", "ALBUMARTISTSORT", "ALBUMSORT", "ARTIST", "ARTISTSORT",
        "COMMENT", "COMPOSER", "COMPOSERSORT", "COPYRIGHT", "GENRE", "ISRC", "LYRICS",
        "MEDIA", "TITLE", "TITLESORT",
    ]
    // TagLib PropertyMap formats whose standard text keys share identical names
    // and semantics across containers (MP4, Vorbis Comment, ID3v2/WAV, APEv2).
    // Fixed-width module/tracker formats (xm, s3m, it) stay format-scoped.
    private static let sharedTextFormats: Set<String> = [
        "mp4",
        "flac", "ogg", "oga", "opus", "spx",
        "mp3", "mp2", "aac", "aiff", "aif", "aifc", "afc", "tta", "wav", "dsf", "dff", "dsdiff",
        "ape", "wv", "mpc",
    ]
    private static let asfSharedTextFormats: Set<String> = ["wma", "asf"]

    static func canShare(key: String, target: MetadataEditorTarget) -> Bool {
        guard sharedTextKeys.contains(key) else { return false }
        let format = target.propertyMapFormat
        if sharedTextFormats.contains(format) { return true }
        if asfSharedTextFormats.contains(format) { return key != "COMPOSERSORT" }
        return false
    }

    static func rowID(for key: String, target: MetadataEditorTarget) -> MetadataEditorRow.ID {
        let format = target.propertyMapFormat
        return MetadataEditorRow.ID(key: key, format: canShare(key: key, target: target) ? nil : format)
    }

    private static func hasCompetingAlias(
        for key: String,
        in propertyMap: RawMetadataValueMap
    ) -> Bool {
        guard let field = MetadataEditorDraftKey.semanticFieldForRawBatchCollisionCheck(key) else {
            return false
        }
        return propertyMap.keys.contains { existingKey in
            guard existingKey != key else { return false }
            return MetadataEditorDraftKey.semanticFieldForRawBatchCollisionCheck(existingKey) == field
        }
    }

    static func makeRows(
        targets: [MetadataEditorTarget],
        draftPropertyMaps: [AudioFile.ID: RawMetadataValueMap],
        originalPropertyMaps: [AudioFile.ID: RawMetadataValueMap] = [:]
    ) -> [MetadataEditorRow] {
        let formats = Set(targets.map(\.propertyMapFormat))
        let targetsByFormat = Dictionary(grouping: targets, by: \.propertyMapFormat)
        var presentTargets: [MetadataEditorRow.ID: Set<AudioFile.ID>] = [:]
        for target in targets {
            for key in (draftPropertyMaps[target.id] ?? [:]).keys {
                presentTargets[rowID(for: key, target: target), default: []].insert(target.id)
            }
        }

        return presentTargets.map { id, presentIDs in
            let candidateTargets: [MetadataEditorTarget]
            if let format = id.format {
                let formatTargets = targetsByFormat[format] ?? []
                if let storage = MetadataEditorDraftKey.MP4StorageKey(draftKey: id.key) {
                    // Native atoms (©day, ©grp) batch-fill across MP4 targets
                    // without creating freeforms; freeform siblings (F(DATE),
                    // F(GROUPING), and mixed-case variants) stay scoped to
                    // files that already carry that exact atom.
                    candidateTargets = storage.isNativeAtom
                        ? formatTargets
                        : formatTargets.filter { presentIDs.contains($0.id) }
                } else if MetadataEditorDraftKey.atomKey(for: id.key) != nil {
                    candidateTargets = formatTargets.filter { $0.mp4EditorFieldKey(for: id.key) != nil }
                } else if format == "mp4" {
                    // Only canonical MP4 raw keys whose actual TagLib raw write
                    // destination matches the canonical MP4 target batch-fill
                    // across MP4 files; legacy duplicates, mismatched spellings,
                    // read-only keys, and custom keys stay scoped to files that
                    // already carry them.
                    let nativeEditorFields = Set(formatTargets.flatMap { $0.mp4EditorFieldKeys.values })
                    if MetadataEditorDraftKey.canBatchFillMP4RawKey(
                        id.key,
                        nativeEditorFields: nativeEditorFields
                    ) {
                        candidateTargets = formatTargets
                    } else {
                        candidateTargets = formatTargets.filter { presentIDs.contains($0.id) }
                    }
                } else {
                    candidateTargets = formatTargets
                }
            } else {
                candidateTargets = targets.filter { canShare(key: id.key, target: $0) }
            }

            // Never batch-fill a raw key onto a target that already stores the
            // same semantic field under a competing alias key.
            let fieldTargets = candidateTargets.filter { target in
                presentIDs.contains(target.id)
                    || !hasCompetingAlias(for: id.key, in: draftPropertyMaps[target.id] ?? [:])
            }

            let values = fieldTargets.compactMap { draftPropertyMaps[$0.id]?[id.key] }
            let firstValues = values.first ?? []
            let isUniform = values.count == fieldTargets.count && values.dropFirst().allSatisfy { $0 == firstValues }
            let name = displayName(for: id.key, targets: fieldTargets)
            let isNativeEditorAtom = MetadataEditorDraftKey.atomKey(for: id.key) != nil
                && MetadataEditorDraftKey.MP4StorageKey(draftKey: id.key) == nil
            let label: String
            if let format = id.format, formats.count > 1, !isNativeEditorAtom {
                label = "\(name) (\(format.uppercased()))"
            } else {
                label = name
            }
            let isBlockedMixedCase: Bool
            if let storage = MetadataEditorDraftKey.MP4StorageKey(draftKey: id.key), storage.isMixedCaseFreeform {
                isBlockedMixedCase = fieldTargets.contains { target in
                    let draftMap = draftPropertyMaps[target.id] ?? [:]
                    let originalMap = originalPropertyMaps[target.id] ?? draftMap
                    return MetadataEditorDraftKey.isBlockedMixedCaseMP4Freeform(storage, in: originalMap)
                        || MetadataEditorDraftKey.isBlockedMixedCaseMP4Freeform(storage, in: draftMap)
                }
            } else {
                isBlockedMixedCase = false
            }
            return MetadataEditorRow(
                id: id,
                targetIDs: Set(fieldTargets.map(\.id)),
                value: firstValues.joined(separator: "\n"),
                isMixed: !isUniform,
                displayName: label,
                requiresInspectorForPair: fieldTargets.contains { $0.requiresInspectorForMP4Pair(id.key) },
                isBlockedMixedCaseMP4Freeform: isBlockedMixedCase
            )
        }
        .sorted { lhs, rhs in
            let comparison = lhs.displayName.localizedCaseInsensitiveCompare(rhs.displayName)
            if comparison != .orderedSame { return comparison == .orderedAscending }
            if lhs.key != rhs.key { return lhs.key < rhs.key }
            return (lhs.id.format ?? "") < (rhs.id.format ?? "")
        }
    }

    static func displayName(for key: String, targets: [MetadataEditorTarget]) -> String {
        if let storage = MetadataEditorDraftKey.MP4StorageKey(draftKey: key) {
            let base = MetadataFieldGuide.displayName(for: storage.field)
            if storage.isMixedCaseFreeform, let description = storage.freeformDescription {
                return "\(base) (\(description))"
            }
            return base
        }
        if let atom = MetadataEditorDraftKey.atomKey(for: key) {
            if let field = targets.lazy.compactMap({ $0.mp4EditorFieldKey(for: key) }).first {
                return "\(MetadataFieldGuide.displayName(for: field)) (\(atom))"
            }
            return atom
        }
        if targets.first?.isMP4EditorTarget == true {
            switch key {
            case "TRACKNUMBER": return String(localized: "Track Number and Total Tracks")
            case "DISCNUMBER": return String(localized: "Disc Number and Total Discs")
            default: break
            }
        }
        return MetadataFieldGuide.displayName(forRawKey: key, fileExtensions: targets.map { $0.url.pathExtension })
    }

    static func realignedSelection(
        currentSelection: Set<MetadataEditorRow.ID>,
        preferred: MetadataEditorRow.ID?,
        rows: [MetadataEditorRow]
    ) -> Set<MetadataEditorRow.ID> {
        let validIDs = Set(rows.map(\.id))
        let validSelection = currentSelection.intersection(validIDs)
        if !validSelection.isEmpty { return validSelection }
        if let preferred, validIDs.contains(preferred) { return [preferred] }
        if let first = rows.first { return [first.id] }
        return []
    }
}
