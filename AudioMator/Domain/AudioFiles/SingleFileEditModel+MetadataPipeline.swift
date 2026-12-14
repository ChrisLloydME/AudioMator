import Foundation
import TagLibAudioMetadata

nonisolated extension MetadataEditPayload {
    init(_ edit: SingleFileEditModel) {
        var changedFields = Set(Self.textFieldMappings.map(\.key))
        if edit.year.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            changedFields.remove(.year)
        }
        self.init(
            edit,
            changedFields: changedFields,
            containerFields: Self.containerPatch(from: edit.containerValues),
            originalTrackNumber: nil,
            originalTrackTotal: nil,
            originalDiscNumber: nil,
            originalDiscTotal: nil,
            originalTrackNumberText: nil,
            originalDiscNumberText: nil,
            contentAdvisoryChanged: true,
            trackNumberTextChanged: true,
            discNumberTextChanged: true
        )
    }

    init(_ edit: SingleFileEditModel, comparedTo file: AudioFile) {
        let baseline = SingleFileEditModel(from: file)
        var changedFields: Set<MetadataFieldKey> = []
        for mapping in Self.textFieldMappings where mapping.value(edit) != mapping.value(baseline) {
            changedFields.insert(mapping.key)
        }

        let containerFields = Self.containerPatch(
            from: edit.containerValues,
            comparedTo: baseline.containerValues
        )
        changedFields.formUnion(containerFields.keys)

        let explicitComponentRemovals = Self.explicitComponentRemovals(
            from: edit,
            comparedTo: baseline
        )

        self.init(
            edit,
            changedFields: changedFields,
            containerFields: containerFields,
            originalTrackNumber: baseline.track,
            originalTrackTotal: baseline.trackTotal,
            originalDiscNumber: baseline.disc,
            originalDiscTotal: baseline.discTotal,
            originalTrackNumberText: baseline.trackNumberText,
            originalDiscNumberText: baseline.discNumberText,
            contentAdvisoryChanged: edit.contentAdvisory != baseline.contentAdvisory
                || (edit.clearsUnknownAdvisory && file.advisoryRawValue != nil),
            trackNumberTextChanged: edit.trackNumberText != baseline.trackNumberText ||
                edit.track != baseline.track || edit.trackTotal != baseline.trackTotal,
            discNumberTextChanged: edit.discNumberText != baseline.discNumberText ||
                edit.disc != baseline.disc || edit.discTotal != baseline.discTotal,
            explicitComponentRemovals: explicitComponentRemovals
        )
    }

    private init(
        _ edit: SingleFileEditModel,
        changedFields: Set<MetadataFieldKey>,
        containerFields: [MetadataFieldKey: MetadataPatchValue],
        originalTrackNumber: Int?,
        originalTrackTotal: Int?,
        originalDiscNumber: Int?,
        originalDiscTotal: Int?,
        originalTrackNumberText: String?,
        originalDiscNumberText: String?,
        contentAdvisoryChanged: Bool,
        trackNumberTextChanged: Bool,
        discNumberTextChanged: Bool,
        explicitComponentRemovals: Set<MetadataFieldKey> = []
    ) {
        self.title = edit.title
        self.artist = edit.artist
        self.album = edit.album
        self.composer = edit.composer
        self.genre = edit.genre
        self.comment = edit.comment
        self.year = edit.year
        self.date = edit.date
        self.trackNumber = edit.track
        self.trackTotal = edit.trackTotal
        self.discNumber = edit.disc
        self.discTotal = edit.discTotal
        self.trackNumberText = edit.trackNumberText
        self.discNumberText = edit.discNumberText
        self.originalTrackNumber = originalTrackNumber
        self.originalTrackTotal = originalTrackTotal
        self.originalDiscNumber = originalDiscNumber
        self.originalDiscTotal = originalDiscTotal
        self.originalTrackNumberText = originalTrackNumberText
        self.originalDiscNumberText = originalDiscNumberText
        self.albumArtist = edit.albumArtist
        self.releaseDate = edit.releaseDate
        self.originalReleaseDate = edit.originalReleaseDate
        self.contentGroup = edit.contentGroup
        self.grouping = edit.grouping
        self.work = edit.work
        self.publisher = edit.publisher
        self.isrc = edit.isrc
        self.barcode = edit.barcode
        self.itunesAlbumID = edit.itunesAlbumID
        self.itunesArtistID = edit.itunesArtistID
        self.itunesCatalogID = edit.itunesCatalogID
        self.musicBrainzAlbumID = edit.musicBrainzAlbumID
        self.musicBrainzTrackID = edit.musicBrainzTrackID
        self.musicBrainzReleaseGroupID = edit.musicBrainzReleaseGroupID
        self.lyricist = edit.lyricist
        self.remixer = edit.remixer
        self.producer = edit.producer
        self.engineer = edit.engineer
        self.language = edit.language
        self.mediaType = edit.mediaType
        self.releaseType = edit.releaseType
        self.catalogNumber = edit.catalogNumber
        self.releaseCountry = edit.releaseCountry
        self.copyright = edit.copyright
        self.unsupportedAdvisoryImport = edit.unsupportedAdvisoryImport
        self.contentAdvisory = edit.contentAdvisory
        self.containerFields = containerFields

        switch edit.artworkEditAction {
        case .unchanged:
            self.artwork = .unchanged
        case .replace(let pendingArtwork):
            self.artwork = .replace(data: pendingArtwork.data, mimeType: pendingArtwork.mimeType)
        case .remove:
            self.artwork = .remove
        }
        self.changedFields = changedFields
        self.contentAdvisoryChanged = contentAdvisoryChanged
        self.trackNumberTextChanged = trackNumberTextChanged
        self.discNumberTextChanged = discNumberTextChanged
        self.explicitComponentRemovals = explicitComponentRemovals
    }

    private static func explicitComponentRemovals(
        from edit: SingleFileEditModel,
        comparedTo baseline: SingleFileEditModel
    ) -> Set<MetadataFieldKey> {
        var removals: Set<MetadataFieldKey> = []

        let baselineTrack = AudioTagNumberText.components(from: baseline.trackNumberText)
        let editTrack = AudioTagNumberText.components(from: edit.trackNumberText)
        if baseline.track == 0, edit.track == 0,
           isZeroOrMalformedRawComponent(baselineTrack.number),
           editTrack.number.isEmpty {
            removals.insert(.track)
        }
        if baseline.trackTotal == 0, edit.trackTotal == 0,
           isZeroOrMalformedRawComponent(baselineTrack.total),
           editTrack.total?.isEmpty ?? true {
            removals.insert(.trackTotal)
        }

        let baselineDisc = AudioTagNumberText.components(from: baseline.discNumberText)
        let editDisc = AudioTagNumberText.components(from: edit.discNumberText)
        if baseline.disc == 0, edit.disc == 0,
           isZeroOrMalformedRawComponent(baselineDisc.number),
           editDisc.number.isEmpty {
            removals.insert(.disc)
        }
        if baseline.discTotal == 0, edit.discTotal == 0,
           isZeroOrMalformedRawComponent(baselineDisc.total),
           editDisc.total?.isEmpty ?? true {
            removals.insert(.discTotal)
        }

        return removals
    }

    private static func isZeroOrMalformedRawComponent(_ raw: String?) -> Bool {
        guard let raw else { return false }
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return false }
        guard let parsed = Int(trimmed) else { return true }
        return parsed <= 0
    }

    /// Builds typed patch values only for container fields whose value text
    /// changed. Absence in both projections stays untouched; a removed key is an
    /// explicit removal only when the baseline had a value.
    private static func containerPatch(
        from values: [MetadataFieldKey: ContainerFieldValue],
        comparedTo baseline: [MetadataFieldKey: ContainerFieldValue]? = nil
    ) -> [MetadataFieldKey: MetadataPatchValue] {
        var patch: [MetadataFieldKey: MetadataPatchValue] = [:]
        let editable = Set(ContainerMetadataFieldCatalog.editableKeys)
        let keys = Set(values.keys).union(baseline.map { Set($0.keys) } ?? [])
            .intersection(editable)
        for key in keys {
            let current = values[key]
            let previous = baseline?[key]
            if baseline != nil {
                guard current != previous else { continue }
            }
            guard let current else {
                patch[key] = .remove
                continue
            }
            patch[key] = current.patchValue
        }
        return patch
    }

    private static let textFieldMappings: [(key: MetadataFieldKey, value: @Sendable (SingleFileEditModel) -> String)] = [
        (.title, { $0.title }),
        (.artist, { $0.artist }),
        (.album, { $0.album }),
        (.composer, { $0.composer }),
        (.genre, { $0.genre }),
        (.comment, { $0.comment }),
        // `.year` is the canonical YEAR identity. `.date` is the legacy YEAR
        // alias and must never be submitted for a semantic write.
        (.year, { $0.year }),
        (.standaloneDate, { $0.date }),
        (.albumArtist, { $0.albumArtist }),
        (.releaseDate, { $0.releaseDate }),
        (.originalReleaseDate, { $0.originalReleaseDate }),
        (.contentGroup, { $0.contentGroup }),
        (.grouping, { $0.grouping }),
        (.work, { $0.work }),
        (.publisher, { $0.publisher }),
        (.isrc, { $0.isrc }),
        (.barcode, { $0.barcode }),
        (.itunesAlbumID, { $0.itunesAlbumID }),
        (.itunesArtistID, { $0.itunesArtistID }),
        (.itunesCatalogID, { $0.itunesCatalogID }),
        (.musicBrainzAlbumID, { $0.musicBrainzAlbumID }),
        (.musicBrainzTrackID, { $0.musicBrainzTrackID }),
        (.musicBrainzReleaseGroupID, { $0.musicBrainzReleaseGroupID }),
        (.lyricist, { $0.lyricist }),
        (.remixer, { $0.remixer }),
        (.producer, { $0.producer }),
        (.engineer, { $0.engineer }),
        (.language, { $0.language }),
        (.mediaType, { $0.mediaType }),
        (.releaseType, { $0.releaseType }),
        (.catalogNumber, { $0.catalogNumber }),
        (.releaseCountry, { $0.releaseCountry }),
        (.copyright, { $0.copyright }),
    ]
}
