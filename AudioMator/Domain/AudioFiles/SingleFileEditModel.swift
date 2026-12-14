import Foundation
import TagLibAudioMetadata

nonisolated struct PendingArtwork: Equatable, Sendable {
    let id = UUID()
    let data: Data
    let mimeType: String
}

enum ArtworkEditAction: Equatable {
    case unchanged
    case replace(PendingArtwork)
    case remove
}

nonisolated enum ContentAdvisory: Int, CaseIterable, Identifiable, Sendable {
    case notExplicit = 0
    case explicit = 1
    case clean = 2

    var id: Int { rawValue }

    nonisolated var isExplicit: Bool { self == .explicit }

    static func fromMetadataText(_ value: String) -> ContentAdvisory? {
        let normalized = value.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        switch normalized {
        case "explicit", "yes", "true", "1":
            return .explicit
        case "clean", "cleaned", "2":
            return .clean
        case "not explicit", "notexplicit", "no", "false", "0":
            return .notExplicit
        default:
            return nil
        }
    }

    nonisolated static func fromiTunesExplicitness(_ explicitness: String) -> ContentAdvisory? {
        let normalized = explicitness.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        switch normalized {
        case "explicit":
            return .explicit
        case "clean", "cleaned":
            return .clean
        case "notexplicit", "not explicit":
            return .notExplicit
        default:
            return nil
        }
    }
}

enum ExplicitInspectorSelection: Hashable, Identifiable {
    case unset
    case advisory(ContentAdvisory)
    /// An existing native code that is not one of the four semantic states.
    /// It is displayed and preserved, never coerced to Clean or unset.
    case unknown(String)

    init(contentAdvisory: ContentAdvisory?, rawValue: String? = nil) {
        if let contentAdvisory {
            self = .advisory(contentAdvisory)
        } else if let rawValue, !rawValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            self = .unknown(rawValue)
        } else {
            self = .unset
        }
    }

    var id: String {
        switch self {
        case .unset:
            return "unset"
        case .advisory(let advisory):
            return "advisory-\(advisory.rawValue)"
        case .unknown(let rawValue):
            return "unknown-\(rawValue)"
        }
    }

    var contentAdvisory: ContentAdvisory? {
        switch self {
        case .unset, .unknown:
            return nil
        case .advisory(let advisory):
            return advisory
        }
    }

}

nonisolated struct SingleFileEditModel {
    var title: String
    var artist: String
    var album: String
    var composer: String
    var genre: String
    var comment: String
    var track: Int
    var trackTotal: Int
    var disc: Int
    var discTotal: Int
    var year: String
    var date: String
    var originalReleaseDate: String
    var contentGroup: String
    var grouping: String
    var work: String
    var containerValues: [MetadataFieldKey: ContainerFieldValue]
    var trackNumberText: String   // e.g. "1" / "01" / "01/10" (TRCK)
    var discNumberText: String    // e.g. "1" / "1/2" (TPOS)
    var albumArtist: String
    var releaseDate: String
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
    var contentAdvisory: ContentAdvisory?
    /// Explicit user intent to remove an unrepresentable native advisory code
    /// (for example MP4 `rtng=4`). Unknown codes must never become absence
    /// merely because another field is saved.
    var unsupportedAdvisoryImport: String? = nil
    var clearsUnknownAdvisory: Bool
    var artworkEditAction: ArtworkEditAction


    init(
        title: String = "",
        artist: String = "",
        album: String = "",
        composer: String = "",
        genre: String = "",
        comment: String = "",
        track: Int = 0,
        trackTotal: Int = 0,
        disc: Int = 0,
        discTotal: Int = 0,
        year: String = "",
        date: String = "",
        originalReleaseDate: String = "",
        contentGroup: String = "",
        grouping: String = "",
        work: String = "",
        containerValues: [MetadataFieldKey: ContainerFieldValue] = [:],
        trackNumberText: String = "",
        discNumberText: String = "",
        albumArtist: String = "",
        releaseDate: String = "",
        publisher: String = "",
        isrc: String = "",
        barcode: String = "",
        itunesAlbumID: String = "",
        itunesArtistID: String = "",
        itunesCatalogID: String = "",
        musicBrainzAlbumID: String = "",
        musicBrainzTrackID: String = "",
        musicBrainzReleaseGroupID: String = "",
        lyricist: String = "",
        remixer: String = "",
        producer: String = "",
        engineer: String = "",
        language: String = "",
        mediaType: String = "",
        releaseType: String = "",
        catalogNumber: String = "",
        releaseCountry: String = "",
        copyright: String = "",
        contentAdvisory: ContentAdvisory? = nil,
        clearsUnknownAdvisory: Bool = false,
        artworkEditAction: ArtworkEditAction = .unchanged
    ) {
        self.title = title
        self.artist = artist
        self.album = album
        self.composer = composer
        self.genre = genre
        self.comment = comment
        self.track = track
        self.trackTotal = trackTotal
        self.disc = disc
        self.discTotal = discTotal
        self.year = year
        self.date = date
        self.originalReleaseDate = originalReleaseDate
        self.contentGroup = contentGroup
        self.grouping = grouping
        self.work = work
        self.containerValues = containerValues
        self.trackNumberText = trackNumberText
        self.discNumberText = discNumberText
        self.albumArtist = albumArtist
        self.releaseDate = releaseDate
        self.publisher = publisher
        self.isrc = isrc
        self.barcode = barcode
        self.itunesAlbumID = itunesAlbumID
        self.itunesArtistID = itunesArtistID
        self.itunesCatalogID = itunesCatalogID
        self.musicBrainzAlbumID = musicBrainzAlbumID
        self.musicBrainzTrackID = musicBrainzTrackID
        self.musicBrainzReleaseGroupID = musicBrainzReleaseGroupID
        self.lyricist = lyricist
        self.remixer = remixer
        self.producer = producer
        self.engineer = engineer
        self.language = language
        self.mediaType = mediaType
        self.releaseType = releaseType
        self.catalogNumber = catalogNumber
        self.releaseCountry = releaseCountry
        self.copyright = copyright
        self.contentAdvisory = contentAdvisory
        self.clearsUnknownAdvisory = clearsUnknownAdvisory
        self.artworkEditAction = artworkEditAction
    }

    init(from file: AudioFile) {
        self.init(
            title: file.title,
            artist: file.artist,
            album: file.album,
            composer: file.composer,
            genre: file.genre,
            comment: file.comment,
            track: file.track,
            trackTotal: file.trackTotal,
            disc: file.disc,
            discTotal: file.discTotal,
            year: file.year,
            date: file.date,
            originalReleaseDate: file.originalReleaseDate,
            contentGroup: file.contentGroup,
            grouping: file.grouping,
            work: file.work,
            containerValues: file.containerValues,
            trackNumberText: file.trackNumberText,
            discNumberText: file.discNumberText,
            albumArtist: file.albumArtist,
            releaseDate: file.releaseDate,
            publisher: file.publisher,
            isrc: file.isrc,
            barcode: file.barcode,
            itunesAlbumID: file.itunesAlbumID,
            itunesArtistID: file.itunesArtistID,
            itunesCatalogID: file.itunesCatalogID,
            musicBrainzAlbumID: file.musicBrainzAlbumID,
            musicBrainzTrackID: file.musicBrainzTrackID,
            musicBrainzReleaseGroupID: file.musicBrainzReleaseGroupID,
            lyricist: file.lyricist,
            remixer: file.remixer,
            producer: file.producer,
            engineer: file.engineer,
            language: file.language,
            mediaType: file.mediaType,
            releaseType: file.releaseType,
            catalogNumber: file.catalogNumber,
            releaseCountry: file.releaseCountry,
            copyright: file.copyright,
            contentAdvisory: file.contentAdvisory
        )
    }

    static let editableTextFieldDescriptors: [(label: String, value: @Sendable (SingleFileEditModel) -> String)] = [
        ("Title", { $0.title }),
        ("Artist", { $0.artist }),
        ("Album", { $0.album }),
        ("Album Artist", { $0.albumArtist }),
        ("Composer", { $0.composer }),
        ("Genre", { $0.genre }),
        ("Comment", { $0.comment }),
        ("Year", { $0.year }),
        ("Date", { $0.date }),
        ("Release Date", { $0.releaseDate }),
        ("Original Release Date", { $0.originalReleaseDate }),
        ("Content Group", { $0.contentGroup }),
        ("Grouping", { $0.grouping }),
        ("Work", { $0.work }),
        ("Publisher", { $0.publisher }),
        ("Copyright", { $0.copyright }),
        ("ISRC", { $0.isrc }),
        ("Barcode", { $0.barcode }),
        ("iTunes Album ID", { $0.itunesAlbumID }),
        ("iTunes Artist ID", { $0.itunesArtistID }),
        ("iTunes Catalog ID", { $0.itunesCatalogID }),
        ("MusicBrainz Album ID", { $0.musicBrainzAlbumID }),
        ("MusicBrainz Track ID", { $0.musicBrainzTrackID }),
        ("MusicBrainz Release Group ID", { $0.musicBrainzReleaseGroupID }),
        ("Lyricist", { $0.lyricist }),
        ("Remixer", { $0.remixer }),
        ("Producer", { $0.producer }),
        ("Engineer", { $0.engineer }),
        ("Language", { $0.language }),
        ("Media Type", { $0.mediaType }),
        ("Release Type", { $0.releaseType }),
        ("Catalog Number", { $0.catalogNumber }),
        ("Release Country", { $0.releaseCountry })
    ]

    func hasUnsavedChanges(comparedTo file: AudioFile) -> Bool {
        let baseline = SingleFileEditModel(from: file)

        let hasTextChanges = Self.editableTextFieldDescriptors.contains { descriptor in
            descriptor.value(self) != descriptor.value(baseline)
        }
        let hasMetadataChanges =
            hasTextChanges ||
            track != baseline.track ||
            trackTotal != baseline.trackTotal ||
            disc != baseline.disc ||
            discTotal != baseline.discTotal ||
            trackNumberFieldText != baseline.trackNumberFieldText ||
            trackTotalFieldText != baseline.trackTotalFieldText ||
            discNumberFieldText != baseline.discNumberFieldText ||
            discTotalFieldText != baseline.discTotalFieldText ||
            presentContainerValues != baseline.presentContainerValues ||
            contentAdvisory != baseline.contentAdvisory ||
            unsupportedAdvisoryImport != nil ||
            clearsUnknownAdvisory != baseline.clearsUnknownAdvisory

        switch artworkEditAction {
        case .unchanged:
            return hasMetadataChanges
        case .replace:
            return true
        case .remove:
            return hasMetadataChanges || file.artworkData != nil
        }
    }

    func changedFieldSummaries(comparedTo file: AudioFile) -> [String] {
        let baseline = SingleFileEditModel(from: file)
        var lines: [String] = []

        for descriptor in Self.editableTextFieldDescriptors {
            let liveValue = descriptor.value(self)
            let baseValue = descriptor.value(baseline)
            if liveValue != baseValue {
                lines.append("\(descriptor.label): \(liveValue)")
            }
        }

        if track != baseline.track || trackNumberFieldText != baseline.trackNumberFieldText {
            lines.append("Track Number: \(trackNumberFieldText)")
        }
        if trackTotal != baseline.trackTotal || trackTotalFieldText != baseline.trackTotalFieldText {
            lines.append("Total Tracks: \(trackTotalFieldText)")
        }
        if disc != baseline.disc || discNumberFieldText != baseline.discNumberFieldText {
            lines.append("Disc Number: \(discNumberFieldText)")
        }
        if discTotal != baseline.discTotal || discTotalFieldText != baseline.discTotalFieldText {
            lines.append("Total Discs: \(discTotalFieldText)")
        }

        if contentAdvisory != baseline.contentAdvisory
            || unsupportedAdvisoryImport != nil
            || clearsUnknownAdvisory != baseline.clearsUnknownAdvisory {
            let advisoryText: String
            if let unsupportedAdvisoryImport {
                advisoryText = unsupportedAdvisoryImport
            } else {
                switch contentAdvisory {
                case .explicit:
                    advisoryText = String(localized: "Explicit")
                case .clean:
                    advisoryText = String(localized: "Clean")
                case .notExplicit:
                    advisoryText = String(localized: "Not Explicit")
                case nil:
                    advisoryText = String(localized: "Not Set")
                }
            }
            lines.append("Explicit Advisory: \(advisoryText)")
        }

        let liveContainer = presentContainerValues
        let baseContainer = baseline.presentContainerValues
        if liveContainer != baseContainer {
            var orderedKeys = ContainerMetadataFieldCatalog.editableKeys
            let extraKeys = Set(liveContainer.keys).union(baseContainer.keys)
                .subtracting(orderedKeys)
                .sorted { $0.rawValue < $1.rawValue }
            orderedKeys.append(contentsOf: extraKeys)
            for key in orderedKeys where liveContainer[key] != baseContainer[key] {
                let label = MetadataFieldRegistry.schema(for: key)?.displayName ?? key.rawValue
                let value = liveContainer[key]?.displayText ?? ""
                lines.append("\(label): \(value)")
            }
        }

        switch artworkEditAction {
        case .unchanged:
            break
        case .replace:
            lines.append(String(localized: "Artwork: changed"))
        case .remove:
            if file.artworkData != nil {
                lines.append(String(localized: "Artwork: removed"))
            }
        }

        return lines
    }

    // An empty typed text value is an explicit removal, equivalent to an
    // already absent value for dirty-state purposes. Keep false and zero.
    private var presentContainerValues: [MetadataFieldKey: ContainerFieldValue] {
        containerValues.filter { $0.value.patchValue != .remove }
    }

    var trackNumberFieldText: String {
        NumberPairDisplayText.number(rawText: trackNumberText, number: track, total: trackTotal)
    }

    var trackTotalFieldText: String {
        NumberPairDisplayText.total(rawText: trackNumberText, number: track, total: trackTotal)
    }

    var discNumberFieldText: String {
        NumberPairDisplayText.number(rawText: discNumberText, number: disc, total: discTotal)
    }

    var discTotalFieldText: String {
        NumberPairDisplayText.total(rawText: discNumberText, number: disc, total: discTotal)
    }

    mutating func setTrackNumberFieldText(_ text: String) {
        guard text != trackNumberFieldText else { return }
        let pair = AudioTagNumberPair(rawText: trackNumberText, number: track, total: trackTotal)
            .replacingNumberText(text)
        applyTrackPair(pair)
    }

    mutating func setTrackTotalFieldText(_ text: String) {
        guard text != trackTotalFieldText else { return }
        let pair = AudioTagNumberPair(rawText: trackNumberText, number: track, total: trackTotal)
            .replacingTotalText(text)
        applyTrackPair(pair)
    }

    mutating func setDiscNumberFieldText(_ text: String) {
        guard text != discNumberFieldText else { return }
        let pair = AudioTagNumberPair(rawText: discNumberText, number: disc, total: discTotal)
            .replacingNumberText(text)
        applyDiscPair(pair)
    }

    mutating func setDiscTotalFieldText(_ text: String) {
        guard text != discTotalFieldText else { return }
        let pair = AudioTagNumberPair(rawText: discNumberText, number: disc, total: discTotal)
            .replacingTotalText(text)
        applyDiscPair(pair)
    }

    mutating func setTrackNumberText(_ text: String) {
        applyTrackPair(Self.replacementNumberPair(from: text, preservingTotal: trackTotal))
    }

    mutating func setDiscNumberText(_ text: String) {
        applyDiscPair(Self.replacementNumberPair(from: text, preservingTotal: discTotal))
    }

    private static func replacementNumberPair(
        from text: String,
        preservingTotal existingTotal: Int
    ) -> AudioTagNumberPair {
        let normalizedText = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !normalizedText.isEmpty else {
            return AudioTagNumberPair(rawText: "", number: 0, total: 0)
        }

        let components = AudioTagNumberText.components(from: normalizedText)
        let number = AudioTagNumberText.clampedInteger(fromComponent: components.number)
        let total = components.total.map(AudioTagNumberText.clampedInteger(fromComponent:))
            ?? max(0, existingTotal)

        return AudioTagNumberPair(
            rawText: normalizedText,
            number: number,
            total: total
        )
    }

    nonisolated struct NumberPairRevertSnapshot: Equatable, Sendable {
        let number: Int
        let total: Int
        let rawText: String
    }

    var trackPairSnapshot: NumberPairRevertSnapshot {
        NumberPairRevertSnapshot(number: track, total: trackTotal, rawText: trackNumberText)
    }

    var discPairSnapshot: NumberPairRevertSnapshot {
        NumberPairRevertSnapshot(number: disc, total: discTotal, rawText: discNumberText)
    }

    mutating func restoreTrackPair(_ snapshot: NumberPairRevertSnapshot) {
        track = snapshot.number
        trackTotal = snapshot.total
        trackNumberText = snapshot.rawText
    }

    mutating func restoreDiscPair(_ snapshot: NumberPairRevertSnapshot) {
        disc = snapshot.number
        discTotal = snapshot.total
        discNumberText = snapshot.rawText
    }

    private mutating func applyTrackPair(_ pair: AudioTagNumberPair) {
        track = pair.number
        trackTotal = pair.total
        trackNumberText = pair.canonicalRawText
    }

    private mutating func applyDiscPair(_ pair: AudioTagNumberPair) {
        disc = pair.number
        discTotal = pair.total
        discNumberText = pair.canonicalRawText
    }
}

/// Single owner for the track/disc pair display text.
///
/// The single-file draft and the multi-file value projection must render the
/// same text for the same stored pair; both routes call this projection so
/// inspector previews and dirty-state comparisons cannot drift apart.
nonisolated private enum NumberPairDisplayText {
    nonisolated static func number(rawText: String, number: Int, total: Int) -> String {
        AudioTagNumberPair(rawText: rawText, number: number, total: total).displayedNumberText
    }

    nonisolated static func total(rawText: String, number: Int, total: Int) -> String {
        AudioTagNumberPair(rawText: rawText, number: number, total: total).displayedTotalText
    }
}

enum MultiFileEditableTextField: CaseIterable, Hashable {
    case title
    case artist
    case album
    case composer
    case genre
    case year
    case date
    case originalReleaseDate
    case contentGroup
    case grouping
    case work
    case trackNumber
    case trackTotal
    case discNumber
    case discTotal
    case comment
    case albumArtist
    case releaseDate
    case publisher
    case copyright

    func value(from edit: SingleFileEditModel) -> String {
        switch self {
        case .title:
            return edit.title
        case .artist:
            return edit.artist
        case .album:
            return edit.album
        case .composer:
            return edit.composer
        case .genre:
            return edit.genre
        case .year:
            return edit.year
        case .date:
            return edit.date
        case .originalReleaseDate:
            return edit.originalReleaseDate
        case .contentGroup:
            return edit.contentGroup
        case .grouping:
            return edit.grouping
        case .work:
            return edit.work
        case .trackNumber:
            return edit.trackNumberFieldText
        case .trackTotal:
            return edit.trackTotalFieldText
        case .discNumber:
            return edit.discNumberFieldText
        case .discTotal:
            return edit.discTotalFieldText
        case .comment:
            return edit.comment
        case .albumArtist:
            return edit.albumArtist
        case .releaseDate:
            return edit.releaseDate
        case .publisher:
            return edit.publisher
        case .copyright:
            return edit.copyright
        }
    }

    func value(from file: AudioFile) -> String {
        switch self {
        case .title:
            return file.title
        case .artist:
            return file.artist
        case .album:
            return file.album
        case .composer:
            return file.composer
        case .genre:
            return file.genre
        case .year:
            return file.year
        case .date:
            return file.date
        case .originalReleaseDate:
            return file.originalReleaseDate
        case .contentGroup:
            return file.contentGroup
        case .grouping:
            return file.grouping
        case .work:
            return file.work
        case .trackNumber:
            return NumberPairDisplayText.number(rawText: file.trackNumberText, number: file.track, total: file.trackTotal)
        case .trackTotal:
            return NumberPairDisplayText.total(rawText: file.trackNumberText, number: file.track, total: file.trackTotal)
        case .discNumber:
            return NumberPairDisplayText.number(rawText: file.discNumberText, number: file.disc, total: file.discTotal)
        case .discTotal:
            return NumberPairDisplayText.total(rawText: file.discNumberText, number: file.disc, total: file.discTotal)
        case .comment:
            return file.comment
        case .albumArtist:
            return file.albumArtist
        case .releaseDate:
            return file.releaseDate
        case .publisher:
            return file.publisher
        case .copyright:
            return file.copyright
        }
    }

    func apply(_ text: String, to edit: inout SingleFileEditModel) {
        switch self {
        case .title:
            edit.title = text
        case .artist:
            edit.artist = text
        case .album:
            edit.album = text
        case .composer:
            edit.composer = text
        case .genre:
            edit.genre = text
        case .year:
            edit.year = text
        case .date:
            edit.date = text
        case .originalReleaseDate:
            edit.originalReleaseDate = text
        case .contentGroup:
            edit.contentGroup = text
        case .grouping:
            edit.grouping = text
        case .work:
            edit.work = text
        case .trackNumber:
            edit.setTrackNumberFieldText(text)
        case .trackTotal:
            edit.setTrackTotalFieldText(text)
        case .discNumber:
            edit.setDiscNumberFieldText(text)
        case .discTotal:
            edit.setDiscTotalFieldText(text)
        case .comment:
            edit.comment = text
        case .albumArtist:
            edit.albumArtist = text
        case .releaseDate:
            edit.releaseDate = text
        case .publisher:
            edit.publisher = text
        case .copyright:
            edit.copyright = text
        }
    }
}

enum MultiFileExplicitEditState: Hashable, Identifiable {
    case keepExisting
    case set(ContentAdvisory?)

    var id: String {
        switch self {
        case .keepExisting:
            return "keepExisting"
        case .set(.none):
            return "unset"
        case .set(.some(let advisory)):
            return "set-\(advisory.rawValue)"
        }
    }

}

enum MultiFileArtworkState {
    case none
    case shared(Data)
    case mixed
}

struct MultiFileEditModel {
    var values: SingleFileEditModel
    private(set) var modifiedTextFields: Set<MultiFileEditableTextField>
    private(set) var modifiedContainerFields: Set<MetadataFieldKey>
    let mixedTextFields: Set<MultiFileEditableTextField>
    let initialContentAdvisory: ContentAdvisory??
    let initialArtworkState: MultiFileArtworkState
    var explicitEditState: MultiFileExplicitEditState
    var artworkEditAction: ArtworkEditAction

    init(files: [AudioFile], artworkState: MultiFileArtworkState? = nil) {
        var values = SingleFileEditModel()
        var mixedTextFields = Set<MultiFileEditableTextField>()

        for field in MultiFileEditableTextField.allCases {
            guard let firstFile = files.first else {
                field.apply("", to: &values)
                continue
            }

            let firstValue = field.value(from: firstFile)
            let isMixed = files.dropFirst().contains { field.value(from: $0) != firstValue }
            let mergedValue = isMixed ? "" : firstValue

            field.apply(mergedValue, to: &values)
            if isMixed {
                mixedTextFields.insert(field)
            }
        }

        let initialContentAdvisory: ContentAdvisory??
        if let first = files.first?.contentAdvisory, files.dropFirst().allSatisfy({ $0.contentAdvisory == first }) {
            initialContentAdvisory = .some(first)
        } else if files.allSatisfy({ $0.contentAdvisory == nil }) {
            initialContentAdvisory = .some(nil)
        } else {
            initialContentAdvisory = nil
        }

        self.values = values
        self.modifiedTextFields = []
        self.modifiedContainerFields = []
        self.mixedTextFields = mixedTextFields
        self.initialContentAdvisory = initialContentAdvisory
        self.initialArtworkState = artworkState ?? MultiFileEditModel.resolveArtworkState(for: files)
        self.explicitEditState = .keepExisting
        self.artworkEditAction = .unchanged
    }

    var hasUnsavedChanges: Bool {
        !modifiedTextFields.isEmpty || !modifiedContainerFields.isEmpty
            || explicitEditState != .keepExisting || hasPendingArtworkChange
    }

    func text(for field: MultiFileEditableTextField) -> String {
        field.value(from: values)
    }

    var hasPendingArtworkChange: Bool {
        switch artworkEditAction {
        case .unchanged:
            return false
        case .replace, .remove:
            return true
        }
    }

    var canClearArtwork: Bool {
        switch artworkEditAction {
        case .remove:
            return false
        case .replace:
            return true
        case .unchanged:
            switch initialArtworkState {
            case .none:
                return false
            case .shared, .mixed:
                return true
            }
        }
    }

    struct TextFieldRevertSnapshot: Equatable {
        let field: MultiFileEditableTextField
        let value: String
        let wasModified: Bool
        let trackPair: SingleFileEditModel.NumberPairRevertSnapshot?
        let discPair: SingleFileEditModel.NumberPairRevertSnapshot?
    }

    func isUntouchedMixedTextField(_ field: MultiFileEditableTextField) -> Bool {
        mixedTextFields.contains(field) && !modifiedTextFields.contains(field)
    }

    func textFieldRevertSnapshot(for field: MultiFileEditableTextField) -> TextFieldRevertSnapshot {
        let trackPair: SingleFileEditModel.NumberPairRevertSnapshot?
        let discPair: SingleFileEditModel.NumberPairRevertSnapshot?
        switch field {
        case .trackNumber, .trackTotal:
            trackPair = values.trackPairSnapshot
            discPair = nil
        case .discNumber, .discTotal:
            trackPair = nil
            discPair = values.discPairSnapshot
        default:
            trackPair = nil
            discPair = nil
        }

        return TextFieldRevertSnapshot(
            field: field,
            value: text(for: field),
            wasModified: modifiedTextFields.contains(field),
            trackPair: trackPair,
            discPair: discPair
        )
    }

    mutating func restoreTextField(_ snapshot: TextFieldRevertSnapshot) {
        if let trackPair = snapshot.trackPair {
            values.restoreTrackPair(trackPair)
        } else if let discPair = snapshot.discPair {
            values.restoreDiscPair(discPair)
        } else {
            snapshot.field.apply(snapshot.value, to: &values)
        }

        if snapshot.wasModified {
            modifiedTextFields.insert(snapshot.field)
        } else {
            modifiedTextFields.remove(snapshot.field)
        }
    }

    mutating func setText(_ text: String, for field: MultiFileEditableTextField) {
        field.apply(text, to: &values)
        modifiedTextFields.insert(field)
    }

    mutating func setContainerValue(_ value: ContainerFieldValue, for key: MetadataFieldKey) {
        values.containerValues[key] = value
        modifiedContainerFields.insert(key)
    }

    mutating func setArtworkEditAction(_ action: ArtworkEditAction) {
        artworkEditAction = action
    }

    /// A batch can commit some targets and retain others. Repeating Save must
    /// submit only new intent for a completed target, including after a disk-
    /// priority policy deliberately discarded a conflicting draft field.
    func hasPendingChanges(excluding completed: MultiFileEditModel?) -> Bool {
        modifiedTextFields.contains { isPendingTextEdit($0, excluding: completed) }
            || modifiedContainerFields.contains {
                values.containerValues[$0] != completed?.values.containerValues[$0]
            }
            || (explicitEditState != .keepExisting && explicitEditState != completed?.explicitEditState)
            || (hasPendingArtworkChange && artworkEditAction != completed?.artworkEditAction)
    }

    /// Intent tracking alone cannot determine dirtiness: a setter may receive
    /// the original value or a reverted edit. Compare the effective draft with
    /// this target's captured baseline, after excluding completed batch intent.
    func hasPendingChanges(comparedTo file: AudioFile, excluding completed: MultiFileEditModel? = nil) -> Bool {
        guard hasPendingChanges(excluding: completed) else { return false }
        return applyingChanges(to: file, excluding: completed).hasUnsavedChanges(comparedTo: file)
    }

    private func isPendingTextEdit(_ field: MultiFileEditableTextField, excluding completed: MultiFileEditModel?) -> Bool {
        guard let completed, completed.modifiedTextFields.contains(field) else { return true }
        return text(for: field) != completed.text(for: field)
    }

    func applyingChanges(to file: AudioFile, excluding completed: MultiFileEditModel? = nil) -> SingleFileEditModel {
        var result = SingleFileEditModel(from: file)

        for field in modifiedTextFields where isPendingTextEdit(field, excluding: completed) {
            field.apply(field.value(from: values), to: &result)
        }

        for key in modifiedContainerFields
        where values.containerValues[key] != completed?.values.containerValues[key] {
            if let value = values.containerValues[key] {
                result.containerValues[key] = value
            } else {
                result.containerValues.removeValue(forKey: key)
            }
        }

        switch explicitEditState {
        case .keepExisting:
            break
        case .set(let advisory):
            if explicitEditState != completed?.explicitEditState {
                result.contentAdvisory = advisory
                result.clearsUnknownAdvisory = advisory == nil && file.advisoryRawValue != nil
            }
        }

        if artworkEditAction != completed?.artworkEditAction {
            result.artworkEditAction = artworkEditAction
        }
        return result
    }

    private static func resolveArtworkState(for files: [AudioFile]) -> MultiFileArtworkState {
        guard let firstFile = files.first else { return .none }
        guard let firstArtworkData = firstFile.artworkData else {
            return files.allSatisfy({ $0.artworkData == nil }) ? .none : .mixed
        }

        return files.dropFirst().allSatisfy({ $0.artworkData == firstArtworkData })
            ? .shared(firstArtworkData)
            : .mixed
    }
}
