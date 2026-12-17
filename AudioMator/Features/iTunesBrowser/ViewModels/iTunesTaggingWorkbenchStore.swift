import Foundation
import Combine

nonisolated enum iTunesTagWriteField: String, CaseIterable, Identifiable, Hashable, Sendable {
    case title
    case artist
    case albumArtist
    case album
    case genre
    case trackNumber
    case trackTotal
    case discNumber
    case discTotal
    case releaseDate
    case copyright
    case barcode
    case itunesAlbumID
    case itunesArtistID
    case itunesCatalogID
    case isExplicit

    var id: String { rawValue }
    var writeOrderIndex: Int { Self.allCases.firstIndex(of: self) ?? Int.max }

    var displayName: String {
        switch self {
        case .title: return L10n.string("Title")
        case .artist: return L10n.string("Artist")
        case .albumArtist: return L10n.string("Album Artist")
        case .album: return L10n.string("Album")
        case .genre: return L10n.string("Genre")
        case .trackNumber: return L10n.string("Track Number")
        case .trackTotal: return L10n.string("Total Tracks")
        case .discNumber: return L10n.string("Disc Number")
        case .discTotal: return L10n.string("Total Discs")
        case .releaseDate: return L10n.string("Release Date")
        case .copyright: return L10n.string("Copyright")
        case .barcode: return L10n.string("Barcode")
        case .itunesAlbumID: return L10n.string("iTunes Album ID")
        case .itunesArtistID: return L10n.string("iTunes Artist ID")
        case .itunesCatalogID: return L10n.string("iTunes Catalog ID")
        case .isExplicit: return L10n.string("Explicit")
        }
    }

    var description: String {
        switch self {
        case .title: return L10n.string("Track title from iTunes.")
        case .artist: return L10n.string("Track artist from iTunes.")
        case .albumArtist: return L10n.string("Album artist from iTunes.")
        case .album: return L10n.string("Album title from iTunes.")
        case .genre: return L10n.string("Primary iTunes genre.")
        case .trackNumber: return L10n.string("Matched track index.")
        case .trackTotal: return L10n.string("Total tracks in the iTunes album.")
        case .discNumber: return L10n.string("Matched disc index.")
        case .discTotal: return L10n.string("Total discs in the iTunes album.")
        case .releaseDate: return L10n.string("Release date from iTunes.")
        case .copyright: return L10n.string("Copyright text from iTunes, when available.")
        case .barcode: return L10n.string("UPC/EAN already known from the selected file lookup.")
        case .itunesAlbumID: return L10n.string("iTunes collection ID.")
        case .itunesArtistID: return L10n.string("iTunes artist ID.")
        case .itunesCatalogID: return L10n.string("iTunes track catalog ID.")
        case .isExplicit: return L10n.string("Explicit content flag from iTunes.")
        }
    }

    var isDefaultSelected: Bool {
        switch self {
        case .copyright, .barcode, .trackTotal, .discTotal:
            return false
        case .title, .artist, .albumArtist, .album, .genre, .trackNumber, .discNumber,
             .releaseDate, .itunesAlbumID, .itunesArtistID, .itunesCatalogID, .isExplicit:
            return true
        }
    }

    func localValue(from file: AudioFile) -> String {
        switch self {
        case .title: return file.title
        case .artist: return file.artist
        case .albumArtist: return file.albumArtist
        case .album: return file.album
        case .genre: return file.genre
        case .trackNumber:
            return AudioTagNumberPair(rawText: file.trackNumberText, number: file.track, total: file.trackTotal).displayedNumberText
        case .trackTotal:
            return AudioTagNumberPair(rawText: file.trackNumberText, number: file.track, total: file.trackTotal).displayedTotalText
        case .discNumber:
            return AudioTagNumberPair(rawText: file.discNumberText, number: file.disc, total: file.discTotal).displayedNumberText
        case .discTotal:
            return AudioTagNumberPair(rawText: file.discNumberText, number: file.disc, total: file.discTotal).displayedTotalText
        // Provider Release Date compares only against the stored RELEASEDATE.
        // It never infers from or stands in for YEAR.
        case .releaseDate: return file.releaseDate
        case .copyright: return file.copyright
        case .barcode: return file.barcode
        case .itunesAlbumID: return file.itunesAlbumID
        case .itunesArtistID: return file.itunesArtistID
        case .itunesCatalogID: return file.itunesCatalogID
        case .isExplicit: return file.contentAdvisory?.displayName ?? L10n.string("Unset")
        }
    }

    @MainActor
    func apply(_ value: String, to edit: inout SingleFileEditModel) {
        switch self {
        case .title: edit.title = value
        case .artist: edit.artist = value
        case .albumArtist: edit.albumArtist = value
        case .album: edit.album = value
        case .genre: edit.genre = value
        case .trackNumber: edit.setTrackNumberFieldText(value)
        case .trackTotal: edit.setTrackTotalFieldText(value)
        case .discNumber: edit.setDiscNumberFieldText(value)
        case .discTotal: edit.setDiscTotalFieldText(value)
        case .releaseDate: edit.releaseDate = value
        case .copyright: edit.copyright = value
        case .barcode: edit.barcode = value
        case .itunesAlbumID: edit.itunesAlbumID = value
        case .itunesArtistID: edit.itunesArtistID = value
        case .itunesCatalogID: edit.itunesCatalogID = value
        case .isExplicit: edit.contentAdvisory = ContentAdvisory.fromDisplayName(value)
        }
    }
}

struct iTunesTaggingWriteEntry: Identifiable {
    let fileID: UUID
    let fileName: String
    let values: [iTunesTagWriteField: String]
    /// Frozen from the reviewed observation at plan time. Nil means the plan row
    /// had no coherent observation and the entry cannot authorize a write.
    let reviewedWrite: ReviewedMetadataWrite?

    @MainActor
    init(
        file: AudioFile,
        fileName: String? = nil,
        values: [iTunesTagWriteField: String]
    ) {
        var edit = SingleFileEditModel(from: file)
        for (field, value) in values.sorted(by: { $0.key.writeOrderIndex < $1.key.writeOrderIndex }) {
            field.apply(value, to: &edit)
        }
        self.fileID = file.id
        self.fileName = fileName ?? file.url.lastPathComponent
        self.values = values
        self.reviewedWrite = ReviewedMetadataWriteFactory.semanticWrite(
            edit: edit,
            comparedTo: file
        )
    }

    /// Legacy display/ineligibility initializer. Entries built here carry no
    /// reviewed authority and are rejected by the strict apply route.
    init(
        fileID: UUID,
        fileName: String,
        values: [iTunesTagWriteField: String],
        expectedFileFingerprint: AudioFileFingerprint? = nil
    ) {
        self.fileID = fileID
        self.fileName = fileName
        self.values = values
        self.reviewedWrite = nil
        _ = expectedFileFingerprint
    }

    var expectedFileFingerprint: AudioFileFingerprint? {
        reviewedWrite?.target.fingerprint
    }

    var id: UUID { fileID }
}

struct iTunesTaggingFieldChange: Identifiable {
    enum Status: Equatable {
        case same
        case different
        case missingLocal
        case missingRemote
    }

    let field: iTunesTagWriteField
    let localValue: String
    let remoteValue: String
    let status: Status
    let willWrite: Bool

    var id: String { field.rawValue }
}

struct iTunesTaggingPlanRow: Identifiable {
    let fileInput: iTunesFileSearchInput
    let file: AudioFile?
    let track: iTunesTrackResult?
    let changes: [iTunesTaggingFieldChange]
    let issueMessage: String?

    var id: String { fileInput.id }

    @MainActor
    var writeEntry: iTunesTaggingWriteEntry? {
        guard let file else { return nil }
        let values = Dictionary(uniqueKeysWithValues: changes.filter(\.willWrite).map { ($0.field, $0.remoteValue) })
        guard !values.isEmpty else { return nil }
        let entry = iTunesTaggingWriteEntry(file: file, values: values)
        guard entry.reviewedWrite != nil else { return nil }
        return entry
    }
}

struct iTunesTaggingPlan {
    let rows: [iTunesTaggingPlanRow]

    var writeEntries: [iTunesTaggingWriteEntry] { rows.compactMap(\.writeEntry) }
    var changeCount: Int { rows.reduce(0) { $0 + $1.changes.filter(\.willWrite).count } }
    var filesWithChangesCount: Int { writeEntries.count }
    var unresolvedIssueCount: Int { rows.filter { $0.issueMessage != nil }.count }
}

@MainActor
final class iTunesTaggingWorkbenchStore: ObservableObject, Identifiable {
    final class PerformanceProbe {
        private(set) var planBuildCount = 0
        private(set) var planRowBuildCount = 0

        fileprivate func didBuildPlan() {
            planBuildCount += 1
        }

        fileprivate func didBuildPlanRow() {
            planRowBuildCount += 1
        }
    }

    struct AssignmentDraft: Identifiable, Hashable {
        let fileInput: iTunesFileSearchInput
        let initialTrackID: Int?
        let initialReason: String?
        var selectedTrackID: Int?

        var id: String { fileInput.id }
    }

    let id = UUID()
    let detail: iTunesAlbumDetail

    @Published private(set) var assignments: [AssignmentDraft]
    @Published private(set) var availableTracks: [iTunesTrackResult]
    @Published private(set) var loadedFilesByInputID: [String: AudioFile]
    @Published var selectedFields: Set<iTunesTagWriteField>

    private let barcodeValue: String
    private let performanceProbe: PerformanceProbe?
    private let tracksByID: [Int: iTunesTrackResult]
    private var cachedPlan: iTunesTaggingPlan?
    private var cachedPlanRowsByAssignmentID: [String: iTunesTaggingPlanRow] = [:]

    init(
        detail: iTunesAlbumDetail,
        preview: iTunesAlbumMatchPreview,
        loadedFiles: [AudioFile],
        performanceProbe: PerformanceProbe? = nil
    ) {
        self.detail = detail
        self.performanceProbe = performanceProbe
        self.availableTracks = detail.tracks
        self.tracksByID = Dictionary(uniqueKeysWithValues: detail.tracks.map { ($0.trackID, $0) })
        self.loadedFilesByInputID = Dictionary(uniqueKeysWithValues: loadedFiles.map { ($0.id.uuidString, $0) })
        self.selectedFields = Set(iTunesTagWriteField.allCases.filter(\.isDefaultSelected))
        self.barcodeValue = preview.matchedAssignments.first(where: { !$0.file.barcode.isEmpty })?.file.barcode ?? ""

        let autoAssignments = Dictionary(uniqueKeysWithValues: preview.matchedAssignments.map { ($0.file.id, $0) })
        let orderedFiles = preview.matchedAssignments.map(\.file) + preview.unmatchedFiles
        let availableTrackIDs = Set(detail.tracks.map(\.trackID))
        self.assignments = orderedFiles.map { file in
            let auto = autoAssignments[file.id]
            let selectedTrackID = auto?.track.trackID
            return AssignmentDraft(
                fileInput: file,
                initialTrackID: auto?.track.trackID,
                initialReason: auto?.reason,
                selectedTrackID: selectedTrackID.flatMap { availableTrackIDs.contains($0) ? $0 : nil }
            )
        }
    }

    /// Builds a single-track tagging workbench while ensuring the already
    /// verified track remains present in `detail.tracks` even when a partial
    /// album lookup (such as a `limit=200` response) omitted it.
    static func makeSingleTrackStore(
        selectedTrack: iTunesTrackResult,
        albumDetail detail: iTunesAlbumDetail,
        fileInput: iTunesFileSearchInput,
        loadedFiles: [AudioFile]
    ) -> iTunesTaggingWorkbenchStore {
        let resolvedTrack = detail.tracks.first(where: { $0.trackID == selectedTrack.trackID }) ?? selectedTrack
        let resolvedDetail: iTunesAlbumDetail
        if detail.tracks.contains(where: { $0.trackID == resolvedTrack.trackID }) {
            resolvedDetail = detail
        } else {
            var mergedTracks = detail.tracks
            mergedTracks.append(resolvedTrack)
            mergedTracks.sort { lhs, rhs in
                if lhs.discNumber != rhs.discNumber { return lhs.discNumber < rhs.discNumber }
                if lhs.trackNumber != rhs.trackNumber { return lhs.trackNumber < rhs.trackNumber }
                return lhs.trackName < rhs.trackName
            }
            resolvedDetail = iTunesAlbumDetail(
                album: detail.album,
                tracks: mergedTracks,
                selectionMatchPreview: detail.selectionMatchPreview
            )
        }

        let preview = iTunesAlbumMatchPreview(
            totalSelectedFiles: 1,
            matchedAssignments: [
                iTunesAlbumMatchAssignment(
                    id: "\(fileInput.id):\(resolvedTrack.trackID)",
                    file: fileInput,
                    track: resolvedTrack,
                    score: 1,
                    reason: "selected iTunes track"
                )
            ],
            unmatchedFiles: [],
            unassignedTracks: resolvedDetail.tracks.filter { $0.trackID != resolvedTrack.trackID },
            overallScore: 1
        )

        return iTunesTaggingWorkbenchStore(
            detail: resolvedDetail,
            preview: preview,
            loadedFiles: loadedFiles
        )
    }

    static func canOpenAlbumReviewWorkbench(detail: iTunesAlbumDetail, preview: iTunesAlbumMatchPreview) -> Bool {
        preview.totalSelectedFiles > 0 && !detail.tracks.isEmpty
    }

    var availableFields: [iTunesTagWriteField] {
        let selectedTracks = assignments.compactMap { assignment in
            assignment.selectedTrackID.flatMap { tracksByID[$0] }
        }
        return iTunesTagWriteField.allCases.filter { field in
            selectedTracks.contains {
                !remoteValue(for: field, selectedTrack: $0)
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                    .isEmpty
            }
        }
    }

    var selectedAvailableFields: Set<iTunesTagWriteField> {
        selectedFields.intersection(availableFields)
    }

    var plan: iTunesTaggingPlan {
        if let cachedPlan {
            return cachedPlan
        }

        performanceProbe?.didBuildPlan()
        let selectedFields = selectedAvailableFields
        let plan = iTunesTaggingPlan(
            rows: assignments.map { assignment in
                if let cachedRow = cachedPlanRowsByAssignmentID[assignment.id] {
                    return cachedRow
                }

                let row = buildPlanRow(
                    for: assignment,
                    selectedFields: selectedFields,
                    selectedTrack: assignment.selectedTrackID.flatMap { tracksByID[$0] }
                )
                performanceProbe?.didBuildPlanRow()
                cachedPlanRowsByAssignmentID[assignment.id] = row
                return row
            }
        )
        cachedPlan = plan
        return plan
    }

    var hasDuplicateTrackAssignments: Bool {
        !duplicateTrackIDs.isEmpty
    }

    var duplicateTrackIDs: Set<Int> {
        let ids = assignments.compactMap(\.selectedTrackID)
        var seen: Set<Int> = []
        var duplicates: Set<Int> = []
        for id in ids {
            if !seen.insert(id).inserted { duplicates.insert(id) }
        }
        return duplicates
    }

    var canApply: Bool {
        canApply(using: plan)
    }

    func canApply(using plan: iTunesTaggingPlan) -> Bool {
        !selectedAvailableFields.isEmpty && !hasDuplicateTrackAssignments && !plan.writeEntries.isEmpty
    }

    var applyDisabledReason: String? {
        applyDisabledReason(using: plan)
    }

    func applyDisabledReason(using plan: iTunesTaggingPlan) -> String? {
        if selectedAvailableFields.isEmpty { return L10n.string("Select at least one metadata field to apply.") }
        if hasDuplicateTrackAssignments { return L10n.string("Assign each iTunes track to only one file before applying metadata.") }
        if plan.writeEntries.isEmpty { return L10n.string("There are no changes to apply to the loaded files. Check your selected fields and track assignments.") }
        return nil
    }

    func refreshLoadedFiles(_ files: [AudioFile]) {
        invalidateAllPlanRows()
        loadedFilesByInputID = Dictionary(uniqueKeysWithValues: files.map { ($0.id.uuidString, $0) })
    }

    func isFieldSelected(_ field: iTunesTagWriteField) -> Bool {
        selectedFields.contains(field)
    }

    func setFieldSelected(_ isSelected: Bool, for field: iTunesTagWriteField) {
        if isSelected {
            guard !selectedFields.contains(field) else { return }
            invalidateAllPlanRows()
            selectedFields.insert(field)
        } else {
            guard selectedFields.contains(field) else { return }
            invalidateAllPlanRows()
            selectedFields.remove(field)
        }
    }

    func selectAllAvailableFields() {
        let fields = Set(availableFields)
        guard fields != selectedFields else { return }
        invalidateAllPlanRows()
        selectedFields = fields
    }

    func deselectAllFields() {
        guard !selectedFields.isEmpty else { return }
        invalidateAllPlanRows()
        selectedFields.removeAll()
    }

    func selectedTrackID(for assignmentID: String) -> Int? {
        assignments.first(where: { $0.id == assignmentID })?.selectedTrackID
    }

    func updateSelectedTrack(_ trackID: Int?, for assignmentID: String) {
        guard let index = assignments.firstIndex(where: { $0.id == assignmentID }) else { return }
        let validatedTrackID = trackID.flatMap { tracksByID[$0] == nil ? nil : $0 }
        guard assignments[index].selectedTrackID != validatedTrackID else { return }

        invalidatePlanRow(for: assignmentID)
        assignments[index].selectedTrackID = validatedTrackID
    }

    private func invalidateAllPlanRows() {
        cachedPlan = nil
        cachedPlanRowsByAssignmentID.removeAll(keepingCapacity: true)
    }

    private func invalidatePlanRow(for assignmentID: String) {
        cachedPlan = nil
        cachedPlanRowsByAssignmentID[assignmentID] = nil
    }

    private func buildPlanRow(
        for assignment: AssignmentDraft,
        selectedFields: Set<iTunesTagWriteField>,
        selectedTrack: iTunesTrackResult?
    ) -> iTunesTaggingPlanRow {
        let file = loadedFilesByInputID[assignment.fileInput.id]

        let issueMessage: String?
        if let file {
            if ReviewedMetadataTarget(verified: file) == nil {
                issueMessage = String(localized: "This file couldn’t be checked for changes. Choose Reload from Disk from its context menu before applying metadata.")
            } else if selectedTrack == nil {
                issueMessage = "No iTunes track is assigned."
            } else {
                issueMessage = nil
            }
        } else {
            issueMessage = String(localized: "This file is no longer loaded in AudioMator. Import it again before applying changes.")
        }

        let changes: [iTunesTaggingFieldChange] = selectedFields.compactMap { field in
            guard let file else { return nil }
            let localValue = field.localValue(from: file)
            let remoteValue = remoteValue(for: field, selectedTrack: selectedTrack)
            let status = Self.changeStatus(localValue: localValue, remoteValue: remoteValue)
            let willWrite = !remoteValue.isEmpty && status != .same && selectedTrack != nil
            return iTunesTaggingFieldChange(
                field: field,
                localValue: localValue,
                remoteValue: remoteValue,
                status: status,
                willWrite: willWrite
            )
        }
        .sorted { $0.field.writeOrderIndex < $1.field.writeOrderIndex }

        return iTunesTaggingPlanRow(
            fileInput: assignment.fileInput,
            file: file,
            track: selectedTrack,
            changes: changes,
            issueMessage: issueMessage
        )
    }

    private func remoteValue(for field: iTunesTagWriteField, selectedTrack: iTunesTrackResult?) -> String {
        guard let selectedTrack else { return "" }
        switch field {
        case .title: return selectedTrack.trackName
        case .artist: return selectedTrack.artistName
        case .albumArtist: return selectedTrack.collectionArtistName.isEmpty ? detail.album.artistName : selectedTrack.collectionArtistName
        case .album: return detail.album.collectionName
        case .genre: return selectedTrack.primaryGenreName.isEmpty ? detail.album.primaryGenreName : selectedTrack.primaryGenreName
        case .trackNumber: return selectedTrack.trackNumber > 0 ? String(selectedTrack.trackNumber) : ""
        case .trackTotal: return selectedTrack.trackCount > 0 ? String(selectedTrack.trackCount) : ""
        case .discNumber: return selectedTrack.discNumber > 0 ? String(selectedTrack.discNumber) : ""
        case .discTotal: return selectedTrack.discCount > 1 ? String(selectedTrack.discCount) : ""
        case .releaseDate: return selectedTrack.releaseDate.isEmpty ? detail.album.releaseDate : selectedTrack.releaseDate
        case .copyright: return selectedTrack.copyright.isEmpty ? detail.album.copyright : selectedTrack.copyright
        case .barcode: return barcodeValue
        case .itunesAlbumID: return String(detail.album.collectionID)
        case .itunesArtistID: return selectedTrack.artistID.map(String.init) ?? detail.album.artistID.map(String.init) ?? ""
        case .itunesCatalogID: return String(selectedTrack.trackID)
        case .isExplicit:
            // Missing provider explicitness is absent data, not an instruction
            // to clear the local advisory. The display layer may render "Unset",
            // but the plan must leave the field out when the provider is silent.
            return (selectedTrack.contentAdvisory ?? detail.album.contentAdvisory)?.displayName ?? ""
        }
    }

    private static func changeStatus(localValue: String, remoteValue: String) -> iTunesTaggingFieldChange.Status {
        let local = localValue.trimmingCharacters(in: .whitespacesAndNewlines)
        let remote = remoteValue.trimmingCharacters(in: .whitespacesAndNewlines)
        if local.isEmpty && remote.isEmpty { return .same }
        if local.isEmpty { return .missingLocal }
        if remote.isEmpty { return .missingRemote }
        if local == remote { return .same }
        return .different
    }
}
