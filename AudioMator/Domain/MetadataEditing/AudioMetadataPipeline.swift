import Foundation
import TagLibAudioMetadata

enum MetadataArtworkChange: Sendable {
    case unchanged
    case replace(data: Data, mimeType: String)
    case remove
}

struct MetadataEditPayload: Sendable {
    var title: String
    var artist: String
    var album: String
    var composer: String
    var genre: String
    var comment: String
    /// Complete stored YEAR text. Sent as `.year`; never as the legacy `.date`
    /// YEAR-slot alias.
    var year: String
    /// Independent DATE identity. Sent as `.standaloneDate`.
    var date: String
    var trackNumber: Int
    var trackTotal: Int
    var discNumber: Int
    var discTotal: Int
    /// Baseline pair components from the compared source, when known. A
    /// component whose value did not change is omitted so a number-only edit
    /// never removes or rewrites its untouched sibling.
    var originalTrackNumber: Int?
    var originalTrackTotal: Int?
    var originalDiscNumber: Int?
    var originalDiscTotal: Int?
    var originalTrackNumberText: String? = nil
    var originalDiscNumberText: String? = nil
    var trackNumberText: String
    var discNumberText: String
    var albumArtist: String
    var releaseDate: String
    var originalReleaseDate: String
    var contentGroup: String
    var grouping: String
    var work: String
    var publisher: String
    var isrc: String
    var barcode: String
    var itunesAlbumID: String
    var itunesArtistID: String
    var itunesCatalogID: String
    var musicBrainzAlbumID: String
    var musicBrainzTrackID: String
    var musicBrainzReleaseGroupID: String
    var lyricist: String
    var remixer: String
    var producer: String
    var engineer: String
    var language: String
    var mediaType: String
    var releaseType: String
    var catalogNumber: String
    var releaseCountry: String
    var copyright: String
    var unsupportedAdvisoryImport: String?
    var contentAdvisory: ContentAdvisory?
    /// Typed MP4-exclusive and role-aware field intents. Values are already
    /// shape-validated by the semantic editor.
    var containerFields: [MetadataFieldKey: MetadataPatchValue]
    /// Ordered multi-value field intents (such as multi-entry field transfers)
    /// submitted as `.values([String])` rather than flattened display text.
    var multiValueFields: [MetadataFieldKey: [String]] = [:]
    var artwork: MetadataArtworkChange
    var changedFields: Set<MetadataFieldKey>
    var contentAdvisoryChanged: Bool
    var trackNumberTextChanged: Bool
    var discNumberTextChanged: Bool
    /// Number components whose removal cannot be inferred from numeric
    /// comparison (for example malformed loaded raw text that projects
    /// numerically to zero). Only `.track`/`.trackTotal`/`.disc`/`.discTotal`
    /// may appear here; the adapter emits an explicit component removal for
    /// each entry that the numeric comparison did not already produce.
    var explicitComponentRemovals: Set<MetadataFieldKey> = []

    /// Preserve numeric text validation while allowing total-only pairs.
    nonisolated var numberPairValidationMessage: String? {
        if trackNumberTextChanged, !AudioTagNumberText.components(from: trackNumberText).number.isEmpty,
           !AudioTagNumberText.hasIntegerSyntax(AudioTagNumberText.components(from: trackNumberText).number) {
            return String(localized: "This numbering change can’t be saved while Track Number contains text such as “A1”. Enter a numeric track number, or edit these fields in the Metadata Editor.")
        }
        if discNumberTextChanged, !AudioTagNumberText.components(from: discNumberText).number.isEmpty,
           !AudioTagNumberText.hasIntegerSyntax(AudioTagNumberText.components(from: discNumberText).number) {
            return String(localized: "This numbering change can’t be saved while Disc Number contains text such as “B2”. Enter a numeric disc number, or edit these fields in the Metadata Editor.")
        }
        for (changed, text, label, numberLabel) in [
            (trackNumberTextChanged, trackNumberText, "Total Tracks", "Track Number"),
            (discNumberTextChanged, discNumberText, "Total Discs", "Disc Number")
        ] where changed {
            let pair = AudioTagNumberText.components(from: text)
            if let total = pair.total, !AudioTagNumberText.isWritableComponent(total) {
                return String(localized: "For \(label), enter a whole number from 0 to 2147483647, or clear the field.")
            }
            if !AudioTagNumberText.isWritableComponent(pair.number) {
                return String(localized: "For \(numberLabel), enter a whole number from 0 to 2147483647, or clear the field.")
            }
        }
        return nil
    }

    nonisolated struct NumberTextSpellingIntent: Sendable, Equatable {
        let fields: Set<MetadataFieldKey>
        let formattedText: String
    }

    nonisolated var trackNumberTextSpellingIntent: NumberTextSpellingIntent? {
        Self.numberTextSpellingIntent(
            changed: trackNumberTextChanged,
            currentText: trackNumberText,
            originalText: originalTrackNumberText,
            currentNumber: trackNumber,
            originalNumber: originalTrackNumber,
            currentTotal: trackTotal,
            originalTotal: originalTrackTotal,
            explicitRemovals: explicitComponentRemovals,
            numberField: .track,
            totalField: .trackTotal
        )
    }

    nonisolated var discNumberTextSpellingIntent: NumberTextSpellingIntent? {
        Self.numberTextSpellingIntent(
            changed: discNumberTextChanged,
            currentText: discNumberText,
            originalText: originalDiscNumberText,
            currentNumber: discNumber,
            originalNumber: originalDiscNumber,
            currentTotal: discTotal,
            originalTotal: originalDiscTotal,
            explicitRemovals: explicitComponentRemovals,
            numberField: .disc,
            totalField: .discTotal
        )
    }

    nonisolated private static func numberTextSpellingIntent(
        changed: Bool,
        currentText: String,
        originalText: String?,
        currentNumber: Int,
        originalNumber: Int?,
        currentTotal: Int,
        originalTotal: Int?,
        explicitRemovals: Set<MetadataFieldKey>,
        numberField: MetadataFieldKey,
        totalField: MetadataFieldKey
    ) -> NumberTextSpellingIntent? {
        guard changed else { return nil }
        // Clearing a total must route through explicit component removal rather
        // than a slash-less numberText patch, because ID3 treats number-only
        // text patches (such as "03") as preserving the existing total.
        if currentTotal == 0, ((originalTotal ?? 0) > 0 || explicitRemovals.contains(totalField)) {
            return nil
        }
        let trimmedCurrent = currentText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedCurrent.isEmpty else { return nil }
        let current = AudioTagNumberText.components(from: trimmedCurrent)
        let original = originalText.map {
            AudioTagNumberText.components(from: $0.trimmingCharacters(in: .whitespacesAndNewlines))
        }

        if !current.number.isEmpty, !AudioTagNumberText.isWritableComponent(current.number) {
            return nil
        }
        if let total = current.total, !AudioTagNumberText.isWritableComponent(total) {
            return nil
        }

        var fields: Set<MetadataFieldKey> = []

        if currentNumber > 0, !current.number.isEmpty {
            let numberTextChanged = original.map { current.number != $0.number } ?? true
            let numberHasLeadingZero = current.number != String(currentNumber)
            let pureNumberSpellingChange = originalNumber == currentNumber && numberTextChanged
            if numberTextChanged && (numberHasLeadingZero || pureNumberSpellingChange) {
                fields.insert(numberField)
            }
        }

        let currentTotalText = current.total ?? ""
        if currentTotal > 0, !currentTotalText.isEmpty {
            let totalTextChanged = original.map { currentTotalText != ($0.total ?? "") } ?? true
            let totalHasLeadingZero = currentTotalText != String(currentTotal)
            let pureTotalSpellingChange = originalTotal == currentTotal && totalTextChanged
            if totalTextChanged && (totalHasLeadingZero || pureTotalSpellingChange) {
                fields.insert(totalField)
            }
        }

        guard !fields.isEmpty else { return nil }
        return NumberTextSpellingIntent(fields: fields, formattedText: trimmedCurrent)
    }

    /// Every semantic field this payload will touch. Used by conflict groups
    /// and the all-or-nothing capability preflight.
    nonisolated var requestedFields: Set<MetadataFieldKey> {
        var fields = changedFields
        if contentAdvisoryChanged { fields.insert(.explicitContent) }
        if trackNumberTextChanged {
            if originalTrackNumber != trackNumber { fields.insert(.track) }
            if originalTrackTotal != trackTotal { fields.insert(.trackTotal) }
            if let intent = trackNumberTextSpellingIntent {
                fields.formUnion(intent.fields)
            }
        }
        if discNumberTextChanged {
            if originalDiscNumber != discNumber { fields.insert(.disc) }
            if originalDiscTotal != discTotal { fields.insert(.discTotal) }
            if let intent = discNumberTextSpellingIntent {
                fields.formUnion(intent.fields)
            }
        }
        if case .unchanged = artwork {} else { fields.insert(.artwork) }
        fields.formUnion(containerFields.keys)
        fields.formUnion(multiValueFields.keys)
        fields.formUnion(explicitComponentRemovals)
        return fields
    }
}


enum AudioMetadataCommitStatus: Equatable, Sendable {
    case durable
    case durabilityUncertain(String)
}

struct AudioMetadataWriteResult: Sendable {
    let warnings: [String]
    let commitStatus: AudioMetadataCommitStatus

    nonisolated init(
        warnings: [String],
        commitStatus: AudioMetadataCommitStatus = .durable
    ) {
        self.warnings = warnings
        self.commitStatus = commitStatus
    }
}

typealias RawMetadataValueMap = [String: [String]]

protocol AudioMetadataPipeline: Sendable {
    nonisolated var requiresTransactionalDirectoryAccess: Bool { get }
    nonisolated func loadAudioFile(at url: URL, id: UUID) async throws -> AudioFile
    nonisolated func browseAudioFile(at url: URL, id: UUID) async throws -> AudioFile
    nonisolated func conflictSnapshot(for url: URL) throws -> MetadataSnapshot
    nonisolated func metadataFileVersion(at url: URL) throws -> MetadataFileVersion
    nonisolated func rawMetadataDumpText(for url: URL) -> String?
    nonisolated func rawMetadataValueMap(for url: URL) throws -> RawMetadataValueMap
    nonisolated func writeMetadata(
        _ edit: MetadataEditPayload,
        to url: URL,
        expectedVersion: MetadataFileVersion?
    ) throws -> AudioMetadataWriteResult
    nonisolated func writeRawMetadataPatch(
        _ patch: RawMetadataPatch,
        to url: URL,
        expectedVersion: MetadataFileVersion?
    ) throws -> AudioMetadataWriteResult
    nonisolated func writeMetadata(
        _ edit: MetadataEditPayload,
        to url: URL,
        expectedVersion: MetadataFileVersion,
        expectedAudioContent: MetadataAudioContentIdentity
    ) throws -> AudioMetadataWriteResult
    nonisolated func writeRawMetadataPatch(
        _ patch: RawMetadataPatch,
        to url: URL,
        expectedVersion: MetadataFileVersion,
        expectedAudioContent: MetadataAudioContentIdentity
    ) throws -> AudioMetadataWriteResult
    nonisolated func writeMP4EditorPatch(
        _ fields: [MetadataFieldKey: MetadataPatchValue],
        raw: RawMetadataPatch,
        to url: URL,
        expectedVersion: MetadataFileVersion
    ) throws -> AudioMetadataWriteResult
    nonisolated func writeMP4SemanticPatch(
        _ fields: [MetadataFieldKey: MetadataPatchValue],
        to url: URL,
        expectedVersion: MetadataFileVersion
    ) throws -> AudioMetadataWriteResult
    nonisolated func eraseAllMetadata(
        at url: URL,
        expectedVersion: MetadataFileVersion?
    ) throws -> AudioMetadataWriteResult

    // MARK: – Reviewed writes (strict, captured nonoptional revision)

    /// Projects a frozen write intent through the adapter's deterministic encoder
    /// and concrete-format capability information. The projection is plan-time
    /// truth only; it never authorizes a write by itself.
    nonisolated func projectMetadataWrite(
        _ intent: ReviewedMetadataWrite.Intent,
        fileExtension: String
    ) throws -> MetadataWriteProjection

    /// Strict semantic write: the captured nonoptional revision is the only
    /// expected version. Never substitutes a different revision.
    nonisolated func writeReviewedMetadata(
        _ edit: MetadataEditPayload,
        to url: URL,
        expectedVersion: MetadataFileVersion
    ) throws -> AudioMetadataWriteResult

    /// Strict raw patch write with the captured nonoptional revision.
    nonisolated func writeReviewedRawPatch(
        _ patch: RawMetadataPatch,
        to url: URL,
        expectedVersion: MetadataFileVersion
    ) throws -> AudioMetadataWriteResult

    /// Strict erase-all with the captured nonoptional revision. Best effort by
    /// container; the package performs the verified write.
    nonisolated func eraseAllMetadataReviewed(
        at url: URL,
        expectedVersion: MetadataFileVersion
    ) throws -> AudioMetadataWriteResult
}

extension AudioMetadataPipeline {
    nonisolated func browseAudioFile(at url: URL, id: UUID) async throws -> AudioFile {
        try await loadAudioFile(at: url, id: id)
    }

    nonisolated func writeMP4EditorPatch(
        _ fields: [MetadataFieldKey: MetadataPatchValue],
        raw: RawMetadataPatch,
        to url: URL,
        expectedVersion: MetadataFileVersion
    ) throws -> AudioMetadataWriteResult {
        throw CocoaError(.featureUnsupported)
    }

    nonisolated func writeMP4SemanticPatch(
        _ fields: [MetadataFieldKey: MetadataPatchValue],
        to url: URL,
        expectedVersion: MetadataFileVersion
    ) throws -> AudioMetadataWriteResult {
        throw CocoaError(.featureUnsupported)
    }

    nonisolated func writeMetadata(
        _ edit: MetadataEditPayload,
        to url: URL,
        expectedVersion: MetadataFileVersion,
        expectedAudioContent: MetadataAudioContentIdentity
    ) throws -> AudioMetadataWriteResult {
        throw MetadataAudioContentError.unavailable
    }
    nonisolated func writeRawMetadataPatch(
        _ patch: RawMetadataPatch,
        to url: URL,
        expectedVersion: MetadataFileVersion,
        expectedAudioContent: MetadataAudioContentIdentity
    ) throws -> AudioMetadataWriteResult {
        throw MetadataAudioContentError.unavailable
    }

    nonisolated var requiresTransactionalDirectoryAccess: Bool { false }

    nonisolated func conflictSnapshot(for url: URL) throws -> MetadataSnapshot {
        throw CocoaError(.featureUnsupported)
    }

    nonisolated func metadataFileVersion(at url: URL) throws -> MetadataFileVersion {
        throw CocoaError(.featureUnsupported)
    }

    nonisolated func writeRawMetadataValueMap(
        _ valueMap: RawMetadataValueMap,
        to url: URL,
        expectedVersion: MetadataFileVersion?
    ) throws -> AudioMetadataWriteResult {
        let original = try rawMetadataValueMap(for: url)
        let changedValues = valueMap.filter { original[$0.key] != $0.value }
        let removedKeys = Set(original.keys).subtracting(valueMap.keys)
        return try writeRawMetadataPatch(
            RawMetadataPatch(valuesToSet: changedValues, removingKeys: removedKeys),
            to: url,
            expectedVersion: expectedVersion
        )
    }

    // MARK: – Reviewed write defaults

    /// Fakes that do not implement plan-time projection fail closed instead of
    /// guessing capability.
    nonisolated func projectMetadataWrite(
        _ intent: ReviewedMetadataWrite.Intent,
        fileExtension: String
    ) throws -> MetadataWriteProjection {
        throw CocoaError(.featureUnsupported)
    }

    /// Default forwarding for fakes that only implement the optional-version
    /// methods during the migration. Production adapters forward the nonoptional
    /// token directly to the package.
    nonisolated func writeReviewedMetadata(
        _ edit: MetadataEditPayload,
        to url: URL,
        expectedVersion: MetadataFileVersion
    ) throws -> AudioMetadataWriteResult {
        try writeMetadata(edit, to: url, expectedVersion: expectedVersion)
    }

    nonisolated func writeReviewedRawPatch(
        _ patch: RawMetadataPatch,
        to url: URL,
        expectedVersion: MetadataFileVersion
    ) throws -> AudioMetadataWriteResult {
        try writeRawMetadataPatch(patch, to: url, expectedVersion: expectedVersion)
    }

    nonisolated func eraseAllMetadataReviewed(
        at url: URL,
        expectedVersion: MetadataFileVersion
    ) throws -> AudioMetadataWriteResult {
        try eraseAllMetadata(at: url, expectedVersion: expectedVersion)
    }
}
