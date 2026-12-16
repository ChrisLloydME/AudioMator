import Foundation
import TagLibAudioMetadata

struct MetadataConflictError: LocalizedError {
    let fields: [String]

    nonisolated var errorDescription: String? {
        String(localized: "Changes couldn’t be merged because these fields were edited both here and in the file. Your unsaved edits have been kept. Choose how to handle conflicts in Settings. Affected fields:")
            + " " + fields.sorted().joined(separator: ", ")
    }
}

/// Runs inside the file mutation reservation. Unchanged revisions use the saved
/// baseline; rebased writes use a newly verified snapshot. Both retain the
/// dependency's final expected-version guard.
enum MetadataConflictResolver {
    nonisolated private static func validateFileIdentity(
        url: URL,
        originalFingerprint: AudioFileFingerprint
    ) throws -> AudioFileFingerprint {
        let before = try AudioFileFingerprint.capture(at: url)
        // A replacement may be a different recording. A metadata projection
        // cannot establish audio identity, so even priority policies stop here.
        guard before.normalizedPath == originalFingerprint.normalizedPath else {
            throw AudioFileFingerprintValidationError.changedSincePreview(fileName: url.lastPathComponent)
        }

        // Reject every identity component that was available at draft creation.
        if let device = originalFingerprint.fileSystemNumber, before.fileSystemNumber != device {
            throw AudioFileFingerprintValidationError.changedSincePreview(fileName: url.lastPathComponent)
        }
        if let inode = originalFingerprint.fileNumber, before.fileNumber != inode {
            throw AudioFileFingerprintValidationError.changedSincePreview(fileName: url.lastPathComponent)
        }
        if !hasStableIdentity(originalFingerprint) {
            // A same-path snapshot cannot prove this is the original recording.
            // Without a full identity, allow only an unchanged revision; never
            // adopt a new version to make a stale draft writable.
            guard before.fileSize == originalFingerprint.fileSize,
                  before.contentModificationDate == originalFingerprint.contentModificationDate else {
                throw AudioFileFingerprintValidationError.changedSincePreview(fileName: url.lastPathComponent)
            }
        }
        return before
    }

    nonisolated private static func hasStableIdentity(_ fingerprint: AudioFileFingerprint) -> Bool {
        fingerprint.fileSystemNumber != nil && fingerprint.fileNumber != nil
    }

    nonisolated private static func validateFallbackVersion(
        _ version: MetadataFileVersion?,
        originalVersion: MetadataFileVersion?,
        originalFingerprint: AudioFileFingerprint
    ) throws {
        guard !hasStableIdentity(originalFingerprint) else { return }
        guard let originalVersion, version == originalVersion else {
            throw TagLibManagerError.fileChanged
        }
    }

    /// Collect continuity for an existing observation without adopting a new revision.
    nonisolated static func captureAudioContent(
        for observation: AudioFile.Observation,
        pipeline: any AudioMetadataPipeline
    ) throws -> MetadataAudioContentIdentity? {
        if let identity = observation.conflictBaseline.audioContentIdentity { return identity }
        guard try pipeline.metadataFileVersion(at: observation.url) == observation.version else {
            throw TagLibManagerError.fileChanged
        }
        let snapshot = try currentSnapshot(
            pipeline: pipeline, url: observation.url, originalFingerprint: observation.fingerprint,
            originalVersion: observation.version, original: observation.conflictBaseline
        )
        guard snapshot.fileVersion == observation.version else { throw TagLibManagerError.fileChanged }
        return snapshot.audioContentIdentity
    }

    nonisolated static func currentSnapshot(
        pipeline: any AudioMetadataPipeline,
        url: URL,
        originalFingerprint: AudioFileFingerprint,
        originalVersion: MetadataFileVersion?,
        original: MetadataConflictBaseline
    ) throws -> MetadataSnapshot {
        let before = try validateFileIdentity(url: url, originalFingerprint: originalFingerprint)
        let snapshot = try pipeline.conflictSnapshot(for: url)
        guard let version = snapshot.fileVersion,
              before == (try AudioFileFingerprint.capture(at: url)),
              version == (try pipeline.metadataFileVersion(at: url)) else {
            throw TagLibManagerError.fileChanged
        }
        try validateFallbackVersion(version, originalVersion: originalVersion, originalFingerprint: originalFingerprint)
        if version != originalVersion {
            _ = try verifiedAudioIdentity(original: original, snapshot: snapshot)
        }
        return snapshot
    }

    nonisolated static func writeMetadata(
        _ edit: MetadataEditPayload,
        original: MetadataConflictBaseline,
        originalFingerprint: AudioFileFingerprint,
        originalVersion: MetadataFileVersion,
        policy: MetadataConflictPolicy,
        pipeline: any AudioMetadataPipeline,
        url: URL
    ) throws -> AudioMetadataWriteResult {
        _ = try validateFileIdentity(url: url, originalFingerprint: originalFingerprint)
        let currentVersion = try pipeline.metadataFileVersion(at: url)
        try validateFallbackVersion(currentVersion, originalVersion: originalVersion, originalFingerprint: originalFingerprint)
        if currentVersion == originalVersion {
            if try TagLibAudioMetadataPipeline.metadataPatchForWrite(from: edit).isEmpty {
                return try noWriteResult(pipeline: pipeline, url: url, version: originalVersion)
            }
            return try pipeline.writeMetadata(edit, to: url, expectedVersion: originalVersion)
        }
        let snapshot = try currentSnapshot(pipeline: pipeline, url: url, originalFingerprint: originalFingerprint, originalVersion: originalVersion, original: original)
        guard policy != .requireReload else { throw TagLibManagerError.fileChanged }
        let audioIdentity = try verifiedAudioIdentity(original: original, snapshot: snapshot)
        let current = MetadataConflictBaseline(snapshot)
        let patch = try TagLibAudioMetadataPipeline.metadataPatchForWrite(from: edit)
        let fields = edit.requestedFields

        var resolved = edit
        var conflicts: [String] = []
        var discarded: [String] = []
        var visited = Set<MetadataFieldKey>()
        for field in fields {
            let group = fieldGroup(field)
            guard visited.isDisjoint(with: group) else { continue }
            visited.formUnion(group)
            guard !sameState(original, current, fields: group, fileExtension: url.pathExtension) else { continue }
            // Only accept exact single-field raw values as convergence. The
            // basic projection alone can conceal multi-values and aliases.
            let canConverge = group.count == 1
                && !ContainerMetadataFieldCatalog.isContainerExclusive(field)
                && !TagLibDateNativeProjection.isDateIdentity(field)
            let converged = canConverge && patch.fields[field].map {
                matches($0, field: field, current: current)
            } == true
            if converged || policy == .preferDiskChanges {
                resolved.changedFields.subtract(group)
                if group.contains(.explicitContent) { resolved.contentAdvisoryChanged = false }
                if group.contains(.track) { resolved.trackNumberTextChanged = false }
                if group.contains(.disc) { resolved.discNumberTextChanged = false }
                if group.contains(.artwork) { resolved.artwork = .unchanged }
                for key in group {
                    resolved.containerFields.removeValue(forKey: key)
                    resolved.multiValueFields.removeValue(forKey: key)
                }
                if !converged { discarded.append(label(field)) }
            } else if policy == .mergeNonConflicting {
                conflicts.append(label(field))
            }
        }
        guard conflicts.isEmpty else { throw MetadataConflictError(fields: conflicts) }
        let resolvedPatch = try TagLibAudioMetadataPipeline.metadataPatchForWrite(from: resolved)
        let result: AudioMetadataWriteResult
        if resolvedPatch.isEmpty {
            result = try noWriteResult(pipeline: pipeline, url: url, version: snapshot.fileVersion)
        } else {
            result = try pipeline.writeMetadata(resolved, to: url, expectedVersion: try requiredVersion(snapshot), expectedAudioContent: audioIdentity)
        }
        return addingDiscardWarning(discarded, to: result)
    }

    nonisolated static func writeRawMetadata(
        _ draft: RawMetadataValueMap,
        original: MetadataConflictBaseline,
        originalFingerprint: AudioFileFingerprint,
        originalVersion: MetadataFileVersion,
        policy: MetadataConflictPolicy,
        pipeline: any AudioMetadataPipeline,
        url: URL
    ) throws -> AudioMetadataWriteResult {
        let draft = normalizedRawDraft(draft, original: original)
        _ = try validateFileIdentity(url: url, originalFingerprint: originalFingerprint)
        let currentVersion = try pipeline.metadataFileVersion(at: url)
        try validateFallbackVersion(currentVersion, originalVersion: originalVersion, originalFingerprint: originalFingerprint)
        if currentVersion == originalVersion {
            let delta = RawMetadataPatch(
                valuesToSet: draft.filter { original.values[$0.key] != $0.value },
                removingKeys: Set(original.values.keys).subtracting(draft.keys)
            )
            return delta.valuesToSet.isEmpty && delta.removingKeys.isEmpty
                ? try noWriteResult(pipeline: pipeline, url: url, version: originalVersion)
                : try pipeline.writeRawMetadataPatch(delta, to: url, expectedVersion: originalVersion)
        }
        let snapshot = try currentSnapshot(pipeline: pipeline, url: url, originalFingerprint: originalFingerprint, originalVersion: originalVersion, original: original)
        let audioIdentity = try verifiedAudioIdentity(original: original, snapshot: snapshot)
        let current = MetadataConflictBaseline(snapshot)
        let revisionChanged = snapshot.fileVersion != originalVersion
        if revisionChanged && policy == .requireReload { throw TagLibManagerError.fileChanged }
        let editedKeys = Set(original.values.keys).union(draft.keys).filter { original.values[$0] != draft[$0] }
        var merged = current.values
        var visited = Set<String>()
        var conflicts: [String] = []
        var discarded: [String] = []
        for key in editedKeys.sorted() {
            let schemaField = MetadataFieldRegistry.schema(forPropertyMapKey: key)?.key
            let field = schemaField == .custom ? nil : schemaField
            let fields = field.map(fieldGroup) ?? []
            let keys = field.map { _ in propertyKeys(fields) } ?? [key]
            guard visited.isDisjoint(with: keys) else { continue }
            visited.formUnion(keys)
            let currentValues = current.values.filter { keys.contains($0.key) }
            let draftValues = draft.filter { keys.contains($0.key) }
            let changed = fields.isEmpty
                ? !sameCustomState(original, current, key: key)
                : !sameState(original, current, fields: fields, fileExtension: url.pathExtension)
            if revisionChanged && changed && currentValues != draftValues {
                if policy == .mergeNonConflicting {
                    conflicts.append(field.map(label) ?? key)
                    continue
                }
                if policy == .preferDiskChanges {
                    discarded.append(field.map(label) ?? key)
                    continue
                }
            }
            // Replace only the edited semantic group. Other keys, including
            // externally added custom keys and their value arrays, stay intact.
            for groupKey in keys { merged.removeValue(forKey: groupKey) }
            merged.merge(draftValues) { _, draft in draft }
        }
        guard conflicts.isEmpty else { throw MetadataConflictError(fields: conflicts) }
        let delta = RawMetadataPatch(
            valuesToSet: merged.filter { current.values[$0.key] != $0.value },
            removingKeys: Set(current.values.keys).subtracting(merged.keys)
        )
        let result = delta.valuesToSet.isEmpty && delta.removingKeys.isEmpty
            ? try noWriteResult(pipeline: pipeline, url: url, version: snapshot.fileVersion)
            : try pipeline.writeRawMetadataPatch(delta, to: url, expectedVersion: try requiredVersion(snapshot), expectedAudioContent: audioIdentity)
        return addingDiscardWarning(discarded, to: result)
    }

    nonisolated private static func normalizedRawDraft(
        _ draft: RawMetadataValueMap,
        original: MetadataConflictBaseline
    ) -> RawMetadataValueMap {
        var normalized: RawMetadataValueMap = [:]
        for key in draft.keys.sorted() {
            guard let values = draft[key] else { continue }
            let canonicalKey = key.hasPrefix("\0")
                ? key
                : MetadataFieldRegistry.normalizePropertyMapKey(key)
            guard !canonicalKey.isEmpty else { continue }
            if normalized[canonicalKey] == nil || values != original.values[canonicalKey] {
                normalized[canonicalKey] = values
            }
        }
        return normalized
    }

    nonisolated private static func requiredVersion(_ snapshot: MetadataSnapshot) throws -> MetadataFileVersion {
        guard let version = snapshot.fileVersion else { throw TagLibManagerError.fileChanged }
        return version
    }

    nonisolated private static func verifiedAudioIdentity(
        original: MetadataConflictBaseline, snapshot: MetadataSnapshot
    ) throws -> MetadataAudioContentIdentity {
        guard let baseline = original.audioContentIdentity,
              let current = snapshot.audioContentIdentity else {
            throw MetadataAudioContentError.unavailable
        }
        guard baseline == current else { throw MetadataAudioContentError.changed }
        return baseline
    }

    nonisolated private static func noWriteResult(
        pipeline: any AudioMetadataPipeline, url: URL, version: MetadataFileVersion?
    ) throws -> AudioMetadataWriteResult {
        guard let version, version == (try pipeline.metadataFileVersion(at: url)) else {
            throw TagLibManagerError.fileChanged
        }
        return AudioMetadataWriteResult(warnings: [])
    }

    nonisolated private static func addingDiscardWarning(
        _ fields: [String], to result: AudioMetadataWriteResult
    ) -> AudioMetadataWriteResult {
        guard !fields.isEmpty else { return result }
        return AudioMetadataWriteResult(
            warnings: result.warnings + [String(localized: "These fields kept the values already on disk. Your edits to them weren't saved:") + " " + fields.sorted().joined(separator: ", ")],
            commitStatus: result.commitStatus
        )
    }

    nonisolated private static func label(_ field: MetadataFieldKey) -> String {
        MetadataFieldRegistry.schema(for: field)?.displayName ?? field.rawValue
    }

    nonisolated static func fieldGroup(_ field: MetadataFieldKey) -> Set<MetadataFieldKey> {
        switch field {
        case .track, .trackTotal: [.track, .trackTotal]
        case .disc, .discTotal: [.disc, .discTotal]
        // YEAR, DATE, RELEASEDATE and ORIGINALDATE are independent native
        // groups. No date identity is an alias of another.
        case .year: [field]
        case .standaloneDate, .releaseDate, .originalReleaseDate: [field]
        case .performer, .musicianCredits: [.performer, .musicianCredits]
        default: [field]
        }
    }

    nonisolated private static func propertyKeys(_ fields: Set<MetadataFieldKey>) -> Set<String> {
        Set(fields.flatMap { MetadataFieldRegistry.schema(for: $0)?.propertyMapKeys ?? [] }.map { $0.uppercased() })
    }

    nonisolated private static func matches(
        _ value: MetadataPatchValue, field: MetadataFieldKey, current: MetadataConflictBaseline
    ) -> Bool {
        let values: [String]
        switch value {
        case .text(let text): values = [text.trimmingCharacters(in: .whitespacesAndNewlines)]
        case .values(let text): values = text.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
        case .integer(let number): values = [String(number)]
        case .boolean(let flag): values = [flag ? "1" : "0"]
        case .remove: values = []
        }
        let keys = propertyKeys([field])
        let present = current.values.filter { keys.contains($0.key) }
        return values.isEmpty ? present.isEmpty : present.count == 1 && present.values.first == values
    }

    nonisolated private static func sameState(
        _ original: MetadataConflictBaseline, _ current: MetadataConflictBaseline,
        fields: Set<MetadataFieldKey>,
        fileExtension: String
    ) -> Bool {
        // The four date identities are independent conflict groups. Compare
        // exact native frames/atoms/properties instead of the legacy PropertyMap
        // DATE projection, which can alias YEAR and DATE.
        if fields.count == 1, let field = fields.first,
           TagLibDateNativeProjection.isDateIdentity(field) {
            return TagLibDateNativeProjection.values(
                for: field,
                structured: original.structured,
                basicYear: original.yearText,
                fileExtension: fileExtension
            ) == TagLibDateNativeProjection.values(
                for: field,
                structured: current.structured,
                basicYear: current.yearText,
                fileExtension: fileExtension
            )
        }

        let keys = propertyKeys(fields)
        guard original.values.filter({ keys.contains($0.key) }) == current.values.filter({ keys.contains($0.key) }) else { return false }
        let mappings = fields.flatMap { MetadataFieldRegistry.schema(for: $0)?.mappings ?? [] }
        let frameIDs = Set(mappings.filter { $0.format == .id3v2 && $0.storageKind != .userTextFrame }.flatMap(\.keys))
        let userDescriptions = Set(mappings.filter { $0.format == .id3v2 && $0.storageKind == .userTextFrame }.flatMap(\.keys).map { $0.uppercased() })
        let atoms = Set(mappings.filter { $0.format == .mp4 }.flatMap(\.keys))
        let freeforms = Set(mappings.filter { $0.format == .mp4 && $0.storageKind == .mp4Freeform }.flatMap(\.keys).map { $0.replacingOccurrences(of: "----:com.apple.iTunes:", with: "").uppercased() })
        func relevantFrame(_ frame: StructuredID3v2Frame) -> Bool {
            frameIDs.contains(frame.frameID) || (frame.frameID == "TXXX" && userDescriptions.contains((frame.description ?? "").uppercased()))
        }
        func relevantAtom(_ atom: StructuredMP4Atom) -> Bool {
            atoms.contains(atom.key) || freeforms.contains((atom.freeformDescription ?? "").uppercased())
        }
        let old = original.structured
        let new = current.structured
        guard old.id3v2Frames.filter(relevantFrame) == new.id3v2Frames.filter(relevantFrame),
              old.mp4Atoms.filter(relevantAtom) == new.mp4Atoms.filter(relevantAtom),
              old.asfAttributes == new.asfAttributes,
              original.asfPictureContents == current.asfPictureContents else { return false }
        // ASF registry mappings do not enumerate every native alias. Comparing
        // all attributes is conservative and avoids guessing affected roles.
        if fields.contains(.artwork),
           original.artwork != current.artwork || original.id3PictureContents != current.id3PictureContents {
            return false
        }
        if fields.contains(.comment) && old.comments != new.comments { return false }
        if fields.contains(.lyrics) && old.lyrics != new.lyrics { return false }
        return true
    }

    nonisolated private static func sameCustomState(
        _ original: MetadataConflictBaseline, _ current: MetadataConflictBaseline, key: String
    ) -> Bool {
        guard original.values[key] == current.values[key] else { return false }
        // Unknown property keys have no reliable native storage mapping.
        // Be conservative if any native structures changed alongside them.
        return original.structured.id3v2Frames == current.structured.id3v2Frames
            && original.structured.mp4Atoms == current.structured.mp4Atoms
            && original.structured.asfAttributes == current.structured.asfAttributes
            && original.id3PictureContents == current.id3PictureContents
            && original.asfPictureContents == current.asfPictureContents
    }
}
