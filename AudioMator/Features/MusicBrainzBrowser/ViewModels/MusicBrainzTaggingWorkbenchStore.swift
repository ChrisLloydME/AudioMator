import Foundation
import Combine

enum MusicBrainzTagWriteField: String, CaseIterable, Identifiable, Hashable {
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
    case publisher
    case isrc
    case barcode
    case musicBrainzAlbumID
    case musicBrainzTrackID
    case musicBrainzReleaseGroupID
    case language
    case mediaType
    case releaseType
    case catalogNumber
    case releaseCountry
    case composer
    case lyricist
    case producer
    case engineer
    case remixer
    case copyright

    var id: String { rawValue }

    var writeOrderIndex: Int {
        Self.allCases.firstIndex(of: self) ?? Int.max
    }

    var displayName: String {
        switch self {
        case .title:
            return L10n.string("Title")
        case .artist:
            return L10n.string("Artist")
        case .albumArtist:
            return L10n.string("Album Artist")
        case .album:
            return L10n.string("Album")
        case .genre:
            return L10n.string("Genre")
        case .trackNumber:
            return L10n.string("Track Number")
        case .trackTotal:
            return L10n.string("Total Tracks")
        case .discNumber:
            return L10n.string("Disc Number")
        case .discTotal:
            return L10n.string("Total Discs")
        case .releaseDate:
            return L10n.string("Release Date")
        case .publisher:
            return L10n.string("Publisher")
        case .isrc:
            return L10n.string("ISRC")
        case .barcode:
            return L10n.string("Barcode")
        case .musicBrainzAlbumID:
            return L10n.string("MusicBrainz Release ID")
        case .musicBrainzTrackID:
            return L10n.string("MusicBrainz Track ID")
        case .musicBrainzReleaseGroupID:
            return L10n.string("MusicBrainz Release Group ID")
        case .language:
            return L10n.string("Language")
        case .mediaType:
            return L10n.string("Media Type")
        case .releaseType:
            return L10n.string("Release Type")
        case .catalogNumber:
            return L10n.string("Catalog Number")
        case .releaseCountry:
            return L10n.string("Release Country")
        case .composer:
            return L10n.string("Composer")
        case .lyricist:
            return L10n.string("Lyricist")
        case .producer:
            return L10n.string("Producer")
        case .engineer:
            return L10n.string("Engineer")
        case .remixer:
            return L10n.string("Remixer")
        case .copyright:
            return L10n.string("Copyright")
        }
    }

    var description: String {
        switch self {
        case .title:
            return L10n.string("Track title from the matched release track.")
        case .artist:
            return L10n.string("Track artist credit, or the release artist when the track artist is blank.")
        case .albumArtist:
            return L10n.string("Release artist credit.")
        case .album:
            return L10n.string("Release title.")
        case .genre:
            return L10n.string("Release genres from MusicBrainz.")
        case .trackNumber:
            return L10n.string("Matched track index.")
        case .trackTotal:
            return L10n.string("Total tracks from the matched MusicBrainz medium.")
        case .discNumber:
            return L10n.string("Matched disc index.")
        case .discTotal:
            return L10n.string("Total discs from the matched MusicBrainz release.")
        case .releaseDate:
            return L10n.string("Release date from MusicBrainz.")
        case .publisher:
            return L10n.string("Primary label from the release.")
        case .isrc:
            return L10n.string("ISRC codes from the matched track.")
        case .barcode:
            return L10n.string("Release barcode or UPC/EAN.")
        case .musicBrainzAlbumID:
            return L10n.string("MusicBrainz release MBID.")
        case .musicBrainzTrackID:
            return L10n.string("MusicBrainz track MBID.")
        case .musicBrainzReleaseGroupID:
            return L10n.string("MusicBrainz release group MBID.")
        case .language:
            return L10n.string("Release text language.")
        case .mediaType:
            return L10n.string("Release medium format, such as CD or Digital Media.")
        case .releaseType:
            return L10n.string("Release group type, such as Album or EP.")
        case .catalogNumber:
            return L10n.string("Primary catalog number from the release label.")
        case .releaseCountry:
            return L10n.string("Release country code from MusicBrainz.")
        case .composer:
            return L10n.string("Composer credit from the matched recording's relationship data.")
        case .lyricist:
            return L10n.string("Lyricist or writer credits from the matched recording.")
        case .producer:
            return L10n.string("Producer credits from the matched recording.")
        case .engineer:
            return L10n.string("Engineer credits from the matched recording.")
        case .remixer:
            return L10n.string("Remixer credits from the matched recording.")
        case .copyright:
            return L10n.string("Phonographic copyright credits from the matched recording.")
        }
    }

    var isDefaultSelected: Bool {
        switch self {
        case .composer, .lyricist, .producer, .engineer, .remixer, .copyright, .genre,
             .trackTotal, .discTotal:
            return false
        case .title, .artist, .albumArtist, .album, .trackNumber, .discNumber, .releaseDate,
             .publisher, .isrc, .barcode, .musicBrainzAlbumID, .musicBrainzTrackID,
             .musicBrainzReleaseGroupID, .language, .mediaType, .releaseType,
             .catalogNumber, .releaseCountry:
            return true
        }
    }

    var requiresRecordingDetail: Bool {
        switch self {
        case .composer, .lyricist, .producer, .engineer, .remixer, .copyright:
            return true
        case .title, .artist, .albumArtist, .album, .genre, .trackNumber, .trackTotal, .discNumber,
             .discTotal,
             .releaseDate, .publisher, .isrc, .barcode, .musicBrainzAlbumID,
             .musicBrainzTrackID, .musicBrainzReleaseGroupID, .language, .mediaType,
             .releaseType, .catalogNumber, .releaseCountry:
            return false
        }
    }

    func localValue(from file: AudioFile) -> String {
        switch self {
        case .title:
            return file.title
        case .artist:
            return file.artist
        case .albumArtist:
            return file.albumArtist
        case .album:
            return file.album
        case .genre:
            return file.genre
        case .trackNumber:
            return AudioTagNumberPair(
                rawText: file.trackNumberText,
                number: file.track,
                total: file.trackTotal
            ).displayedNumberText
        case .trackTotal:
            return AudioTagNumberPair(
                rawText: file.trackNumberText,
                number: file.track,
                total: file.trackTotal
            ).displayedTotalText
        case .discNumber:
            return AudioTagNumberPair(
                rawText: file.discNumberText,
                number: file.disc,
                total: file.discTotal
            ).displayedNumberText
        case .discTotal:
            return AudioTagNumberPair(
                rawText: file.discNumberText,
                number: file.disc,
                total: file.discTotal
            ).displayedTotalText
        case .releaseDate:
            // Provider Release Date compares only against stored RELEASEDATE.
            return file.releaseDate
        case .publisher:
            return file.publisher
        case .isrc:
            return file.isrc
        case .barcode:
            return file.barcode
        case .musicBrainzAlbumID:
            return file.musicBrainzAlbumID
        case .musicBrainzTrackID:
            return file.musicBrainzTrackID
        case .musicBrainzReleaseGroupID:
            return file.musicBrainzReleaseGroupID
        case .language:
            return file.language
        case .mediaType:
            return file.mediaType
        case .releaseType:
            return file.releaseType
        case .catalogNumber:
            return file.catalogNumber
        case .releaseCountry:
            return file.releaseCountry
        case .composer:
            return file.composer
        case .lyricist:
            return file.lyricist
        case .producer:
            return file.producer
        case .engineer:
            return file.engineer
        case .remixer:
            return file.remixer
        case .copyright:
            return file.copyright
        }
    }

    func apply(_ value: String, to edit: inout SingleFileEditModel) {
        switch self {
        case .title:
            edit.title = value
        case .artist:
            edit.artist = value
        case .albumArtist:
            edit.albumArtist = value
        case .album:
            edit.album = value
        case .genre:
            edit.genre = value
        case .trackNumber:
            edit.setTrackNumberFieldText(value)
        case .trackTotal:
            edit.setTrackTotalFieldText(value)
        case .discNumber:
            edit.setDiscNumberFieldText(value)
        case .discTotal:
            edit.setDiscTotalFieldText(value)
        case .releaseDate:
            edit.releaseDate = value
        case .publisher:
            edit.publisher = value
        case .isrc:
            edit.isrc = value
        case .barcode:
            edit.barcode = value
        case .musicBrainzAlbumID:
            edit.musicBrainzAlbumID = value
        case .musicBrainzTrackID:
            edit.musicBrainzTrackID = value
        case .musicBrainzReleaseGroupID:
            edit.musicBrainzReleaseGroupID = value
        case .language:
            edit.language = value
        case .mediaType:
            edit.mediaType = value
        case .releaseType:
            edit.releaseType = value
        case .catalogNumber:
            edit.catalogNumber = value
        case .releaseCountry:
            edit.releaseCountry = value
        case .composer:
            edit.composer = value
        case .lyricist:
            edit.lyricist = value
        case .producer:
            edit.producer = value
        case .engineer:
            edit.engineer = value
        case .remixer:
            edit.remixer = value
        case .copyright:
            edit.copyright = value
        }
    }
}

struct MusicBrainzTaggingWriteEntry: Identifiable {
    let fileID: UUID
    let fileName: String
    let values: [MusicBrainzTagWriteField: String]
    /// Frozen from the reviewed observation at plan time. Nil means the plan row
    /// had no coherent observation and the entry cannot authorize a write.
    let reviewedWrite: ReviewedMetadataWrite?

    @MainActor
    init(
        file: AudioFile,
        fileName: String? = nil,
        values: [MusicBrainzTagWriteField: String]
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
        values: [MusicBrainzTagWriteField: String],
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

struct MusicBrainzTaggingFieldChange: Identifiable {
    enum Status: Equatable {
        case same
        case different
        case missingLocal
        case missingRemote
    }

    let field: MusicBrainzTagWriteField
    let localValue: String
    let remoteValue: String
    let status: Status
    let willWrite: Bool

    var id: String { field.rawValue }
}

struct MusicBrainzTaggingPlanRow: Identifiable {
    let fileInput: MusicBrainzFileSearchInput
    let file: AudioFile?
    let track: MusicBrainzReleaseMatchTrack?
    let changes: [MusicBrainzTaggingFieldChange]
    let issueMessage: String?

    var id: String { fileInput.id }

    @MainActor
    var writeEntry: MusicBrainzTaggingWriteEntry? {
        guard let file else { return nil }

        let values = Dictionary(
            uniqueKeysWithValues: changes
                .filter(\.willWrite)
                .map { ($0.field, $0.remoteValue) }
        )

        guard !values.isEmpty else { return nil }

        let entry = MusicBrainzTaggingWriteEntry(file: file, values: values)
        guard entry.reviewedWrite != nil else { return nil }
        return entry
    }
}

struct MusicBrainzTaggingPlan {
    let rows: [MusicBrainzTaggingPlanRow]

    var writeEntries: [MusicBrainzTaggingWriteEntry] {
        rows.compactMap(\.writeEntry)
    }

    var changeCount: Int {
        rows.reduce(0) { partialResult, row in
            partialResult + row.changes.filter(\.willWrite).count
        }
    }

    var filesWithChangesCount: Int {
        writeEntries.count
    }

    var unresolvedIssueCount: Int {
        rows.filter { $0.issueMessage != nil }.count
    }
}

@MainActor
final class MusicBrainzTaggingWorkbenchStore: ObservableObject, Identifiable {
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
        let fileInput: MusicBrainzFileSearchInput
        let initialTrackID: String?
        let initialReason: String?
        var selectedTrackID: String?

        var id: String { fileInput.id }
    }

    enum RecordingLookupState: Equatable {
        case idle
        case loading
        case loaded(MusicBrainzRecordingDetail)
        case failed(String)

        var recordingDetail: MusicBrainzRecordingDetail? {
            switch self {
            case .loaded(let detail):
                return detail
            case .idle, .loading, .failed:
                return nil
            }
        }

        var isLoading: Bool {
            if case .loading = self {
                return true
            }
            return false
        }
    }

    let id = UUID()
    let release: MusicBrainzReleaseDetail
    let isRecordingOnly: Bool

    @Published private(set) var assignments: [AssignmentDraft]
    @Published private(set) var availableTracks: [MusicBrainzReleaseMatchTrack]
    @Published private(set) var loadedFilesByInputID: [String: AudioFile]
    @Published var selectedFields: Set<MusicBrainzTagWriteField>
    @Published private(set) var recordingStates: [String: RecordingLookupState] = [:]
    @Published private(set) var fieldAvailabilityRecordingIDs: Set<String> = []
    @Published private(set) var recordingPreloadTargetIDs: Set<String> = []

    private let browserStore: MusicBrainzBrowserStore
    private let performanceProbe: PerformanceProbe?
    private let tracksByID: [String: MusicBrainzReleaseMatchTrack]
    private var recordingLoadTask: Task<Void, Never>?
    private var pendingRecordingIDs: Set<String> = []
    private var recordingLoadOperationID = UUID()
    private var cachedPlan: MusicBrainzTaggingPlan?
    private var cachedPlanRowsByAssignmentID: [String: MusicBrainzTaggingPlanRow] = [:]
    private let releaseArtistCredit: String
    private let publisherName: String
    private let primaryCatalogNumber: String
    private let totalMediumCount: Int
    private let shouldPreloadAllReleaseRecordings: Bool

    init(
        release: MusicBrainzReleaseDetail,
        preview: MusicBrainzReleaseMatchPreview,
        loadedFiles: [AudioFile],
        browserStore: MusicBrainzBrowserStore,
        isRecordingOnly: Bool = false,
        performanceProbe: PerformanceProbe? = nil
    ) {
        let resolvedRecordingOnly = isRecordingOnly
            || release.id.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        self.release = release
        self.isRecordingOnly = resolvedRecordingOnly
        self.browserStore = browserStore
        self.performanceProbe = performanceProbe
        let flattenedTracks = Self.flattenedTracks(from: release, isRecordingOnly: resolvedRecordingOnly)
        self.availableTracks = flattenedTracks
        self.tracksByID = Dictionary(uniqueKeysWithValues: flattenedTracks.map { ($0.id, $0) })
        self.loadedFilesByInputID = Dictionary(
            uniqueKeysWithValues: loadedFiles.map { ($0.id.uuidString, $0) }
        )
        self.selectedFields = Set(MusicBrainzTagWriteField.allCases.filter(\.isDefaultSelected))
        self.releaseArtistCredit = release.artistCredit
        self.publisherName = release.labels.first(where: { !$0.labelName.isEmpty })?.labelName ?? ""
        self.primaryCatalogNumber = release.labels.first(where: { !$0.catalogNumber.isEmpty })?.catalogNumber ?? ""
        self.totalMediumCount = max(release.media.count, 1)
        self.shouldPreloadAllReleaseRecordings = flattenedTracks.count <= MusicBrainzBrowserStore.fullReleaseRecordingPreloadLimit

        let autoAssignments = Dictionary(
            uniqueKeysWithValues: preview.matchedAssignments.map { ($0.file.id, $0) }
        )
        let orderedFiles = preview.matchedAssignments.map(\.file) + preview.unmatchedFiles

        self.assignments = orderedFiles.map { file in
            let autoAssignment = autoAssignments[file.id]
            return AssignmentDraft(
                fileInput: file,
                initialTrackID: autoAssignment?.track.id,
                initialReason: autoAssignment?.reason,
                selectedTrackID: autoAssignment?.track.id
            )
        }

        refreshRecordingPreloadTargets()
    }

    deinit {
        recordingLoadTask?.cancel()
    }

    func cancelPendingRecordingLoads() {
        recordingLoadOperationID = UUID()
        recordingLoadTask?.cancel()
        recordingLoadTask = nil
        pendingRecordingIDs.removeAll()

        var recoveredStates = recordingStates
        for (recordingID, state) in recoveredStates where state.isLoading {
            recoveredStates[recordingID] = .idle
        }
        recordingStates = recoveredStates
    }

    var plan: MusicBrainzTaggingPlan {
        if let cachedPlan {
            return cachedPlan
        }

        performanceProbe?.didBuildPlan()
        let selectedFields = selectedAvailableFields
        let plan = MusicBrainzTaggingPlan(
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

    var availableFields: [MusicBrainzTagWriteField] {
        let selectedTracks = assignments.compactMap { assignment in
            assignment.selectedTrackID.flatMap { tracksByID[$0] }
        }
        return MusicBrainzTagWriteField.allCases.filter { field in
            selectedTracks.contains { track in
                hasRemoteValue(for: field, selectedTrack: track)
            }
        }
    }

    var selectedAvailableFields: Set<MusicBrainzTagWriteField> {
        selectedFields.intersection(availableFields)
    }

    var isLoadingFieldAvailability: Bool {
        guard selectedFields.contains(where: \.requiresRecordingDetail) else { return false }

        return fieldAvailabilityRecordingIDs.contains { recordingID in
            switch recordingState(for: recordingID) {
            case .idle, .loading:
                return true
            case .loaded, .failed:
                return false
            }
        }
    }

    var recordingPreloadCompletedCount: Int {
        recordingPreloadTargetIDs.reduce(into: 0) { count, recordingID in
            switch recordingState(for: recordingID) {
            case .loaded, .failed:
                count += 1
            case .idle, .loading:
                break
            }
        }
    }

    var recordingPreloadTotalCount: Int {
        recordingPreloadTargetIDs.count
    }

    var hasDuplicateTrackAssignments: Bool {
        !duplicateTrackIDs.isEmpty
    }

    var duplicateTrackIDs: Set<String> {
        let ids = assignments.compactMap(\.selectedTrackID)
        var seen: Set<String> = []
        var duplicates: Set<String> = []

        for id in ids {
            if !seen.insert(id).inserted {
                duplicates.insert(id)
            }
        }

        return duplicates
    }

    var hasPendingRecordingLoads: Bool {
        guard selectedFields.contains(where: \.requiresRecordingDetail) else { return false }

        return recordingIDsForAssignedTracks.contains { recordingID in
            recordingState(for: recordingID).isLoading
        }
    }

    var recordingFailureCount: Int {
        guard selectedFields.contains(where: \.requiresRecordingDetail) else { return 0 }

        return recordingIDsForAssignedTracks.reduce(into: 0) { count, recordingID in
            if case .failed = recordingState(for: recordingID) {
                count += 1
            }
        }
    }

    var canApply: Bool {
        canApply(using: plan)
    }

    func canApply(using plan: MusicBrainzTaggingPlan) -> Bool {
        !selectedAvailableFields.isEmpty &&
        !hasDuplicateTrackAssignments &&
        !hasPendingRecordingLoads &&
        !plan.writeEntries.isEmpty
    }

    var applyDisabledReason: String? {
        applyDisabledReason(using: plan)
    }

    func applyDisabledReason(using plan: MusicBrainzTaggingPlan) -> String? {
        if selectedAvailableFields.isEmpty {
            return L10n.string("Select at least one metadata field to apply.")
        }

        if hasDuplicateTrackAssignments {
            return L10n.string("Assign each MusicBrainz track to only one file before applying metadata.")
        }

        if hasPendingRecordingLoads {
            return L10n.string("Recording details are still loading. Wait for them to finish before applying metadata.")
        }

        if plan.writeEntries.isEmpty {
            return L10n.string("There are no changes to apply to the loaded files. Check your selected fields and track assignments.")
        }

        return nil
    }

    func refreshLoadedFiles(_ files: [AudioFile]) {
        invalidateAllPlanRows()
        loadedFilesByInputID = Dictionary(
            uniqueKeysWithValues: files.map { ($0.id.uuidString, $0) }
        )
    }

    func isFieldSelected(_ field: MusicBrainzTagWriteField) -> Bool {
        selectedFields.contains(field)
    }

    func setFieldSelected(_ isSelected: Bool, for field: MusicBrainzTagWriteField) {
        if isSelected {
            if !selectedFields.contains(field) {
                invalidateAllPlanRows()
                selectedFields.insert(field)
            }
            if field.requiresRecordingDetail {
                ensureRecordingDataIfNeeded()
            }
        } else {
            guard selectedFields.contains(field) else { return }
            invalidateAllPlanRows()
            selectedFields.remove(field)
        }
    }

    func selectAllAvailableFields() {
        let fields = Set(availableFields)
        if fields != selectedFields {
            invalidateAllPlanRows()
            selectedFields = fields
        }

        if selectedAvailableFields.contains(where: \.requiresRecordingDetail) {
            ensureRecordingDataIfNeeded()
        }
    }

    func deselectAllFields() {
        guard !selectedFields.isEmpty else { return }
        invalidateAllPlanRows()
        selectedFields.removeAll()
    }

    func selectedTrackID(for assignmentID: String) -> String? {
        assignments.first(where: { $0.id == assignmentID })?.selectedTrackID
    }

    func updateSelectedTrack(_ trackID: String?, for assignmentID: String) {
        guard let index = assignments.firstIndex(where: { $0.id == assignmentID }) else { return }
        guard assignments[index].selectedTrackID != trackID else {
            refreshRecordingPreloadTargets()
            if selectedAvailableFields.contains(where: \.requiresRecordingDetail) {
                ensureRecordingDataIfNeeded()
            }
            return
        }
        invalidatePlanRow(for: assignmentID)
        assignments[index].selectedTrackID = trackID

        refreshRecordingPreloadTargets()

        if selectedAvailableFields.contains(where: \.requiresRecordingDetail) {
            ensureRecordingDataIfNeeded()
        }
    }

    func track(for assignment: AssignmentDraft) -> MusicBrainzReleaseMatchTrack? {
        guard let selectedTrackID = assignment.selectedTrackID else { return nil }
        return tracksByID[selectedTrackID]
    }

    func recordingState(for recordingID: String) -> RecordingLookupState {
        recordingStates[recordingID] ?? .idle
    }

    func ensureRecordingDataIfNeeded() {
        guard selectedFields.contains(where: \.requiresRecordingDetail) else { return }
        refreshRecordingPreloadTargets()
    }

    private var recordingIDsForAssignedTracks: Set<String> {
        Set(
            assignments.compactMap { assignment in
                track(for: assignment)?.recordingID
            }
            .filter { !$0.isEmpty }
        )
    }

    private var recordingIDsForReleaseTracks: Set<String> {
        Set(availableTracks.map(\.recordingID).filter { !$0.isEmpty })
    }

    private func refreshRecordingPreloadTargets() {
        fieldAvailabilityRecordingIDs = recordingIDsForAssignedTracks

        if shouldPreloadAllReleaseRecordings {
            recordingPreloadTargetIDs = recordingIDsForReleaseTracks
        } else {
            recordingPreloadTargetIDs.formUnion(recordingIDsForAssignedTracks)
        }

        ensureRecordingDataIfNeeded(for: recordingPreloadTargetIDs)
    }

    private func ensureRecordingDataIfNeeded(for recordingIDs: Set<String>) {
        var updatedStates = recordingStates
        var unresolvedRecordingIDs: Set<String> = []

        for recordingID in recordingIDs.sorted() {
            let currentState = recordingStates[recordingID] ?? .idle
            guard case .idle = currentState else { continue }

            if let cachedDetail = browserStore.cachedRecordingDetail(id: recordingID) {
                updatedStates[recordingID] = .loaded(cachedDetail)
                continue
            }

            updatedStates[recordingID] = .loading
            unresolvedRecordingIDs.insert(recordingID)
        }

        guard updatedStates != recordingStates else { return }
        recordingStates = updatedStates
        pendingRecordingIDs.formUnion(unresolvedRecordingIDs)
        startRecordingLoadIfNeeded()
    }

    private func startRecordingLoadIfNeeded() {
        guard recordingLoadTask == nil, !pendingRecordingIDs.isEmpty else { return }

        let operationID = UUID()
        recordingLoadOperationID = operationID
        let detailStore = browserStore

        recordingLoadTask = Task { [weak self, detailStore] in
            while !Task.isCancelled {
                guard let recordingID = self?.dequeueNextRecordingID() else { break }

                do {
                    let detail = try await detailStore.recordingDetail(id: recordingID)
                    guard !Task.isCancelled else { return }
                    self?.finishRecordingLoad(
                        recordingID: recordingID,
                        state: .loaded(detail),
                        operationID: operationID
                    )
                } catch is CancellationError {
                    return
                } catch {
                    guard !Task.isCancelled else { return }
                    self?.finishRecordingLoad(
                        recordingID: recordingID,
                        state: .failed(
                            (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
                        ),
                        operationID: operationID
                    )
                }
            }

            self?.finishRecordingLoadOperation(operationID: operationID)
        }
    }

    private func dequeueNextRecordingID() -> String? {
        guard let recordingID = pendingRecordingIDs.sorted().first else { return nil }
        pendingRecordingIDs.remove(recordingID)
        return recordingID
    }

    private func finishRecordingLoad(
        recordingID: String,
        state: RecordingLookupState,
        operationID: UUID
    ) {
        guard recordingLoadOperationID == operationID else { return }
        if selectedFields.contains(where: \.requiresRecordingDetail) {
            invalidatePlanRows(forRecordingID: recordingID)
        }
        recordingStates[recordingID] = state
    }

    private func finishRecordingLoadOperation(operationID: UUID) {
        guard recordingLoadOperationID == operationID else { return }
        recordingLoadTask = nil
        startRecordingLoadIfNeeded()
    }

    private func invalidateAllPlanRows() {
        cachedPlan = nil
        cachedPlanRowsByAssignmentID.removeAll(keepingCapacity: true)
    }

    private func invalidatePlanRow(for assignmentID: String) {
        cachedPlan = nil
        cachedPlanRowsByAssignmentID[assignmentID] = nil
    }

    private func invalidatePlanRows(forRecordingID recordingID: String) {
        cachedPlan = nil
        for assignment in assignments {
            guard
                let trackID = assignment.selectedTrackID,
                tracksByID[trackID]?.recordingID == recordingID
            else {
                continue
            }
            cachedPlanRowsByAssignmentID[assignment.id] = nil
        }
    }

    private func buildPlanRow(
        for assignment: AssignmentDraft,
        selectedFields: Set<MusicBrainzTagWriteField>,
        selectedTrack: MusicBrainzReleaseMatchTrack?
    ) -> MusicBrainzTaggingPlanRow {
        let file = loadedFilesByInputID[assignment.fileInput.id]

        let issueMessage: String?
        if let file {
            if ReviewedMetadataTarget(verified: file) == nil {
                issueMessage = String(localized: "This file couldn’t be checked for changes. Choose Reload from Disk from its context menu before applying metadata.")
            } else if selectedTrack == nil {
                issueMessage = "No MusicBrainz track is assigned."
            } else {
                issueMessage = nil
            }
        } else {
            issueMessage = String(localized: "This file is no longer loaded in AudioMator. Import it again before applying changes.")
        }

        let changes: [MusicBrainzTaggingFieldChange] = selectedFields.compactMap { field in
            guard let file else { return nil }
            let localValue = field.localValue(from: file)
            let remoteValue = remoteValue(
                for: field,
                selectedTrack: selectedTrack
            )
            let status = Self.changeStatus(localValue: localValue, remoteValue: remoteValue)
            let willWrite = !remoteValue.isEmpty && status != .same && selectedTrack != nil

            return MusicBrainzTaggingFieldChange(
                field: field,
                localValue: localValue,
                remoteValue: remoteValue,
                status: status,
                willWrite: willWrite
            )
        }
        .sorted { $0.field.writeOrderIndex < $1.field.writeOrderIndex }

        return MusicBrainzTaggingPlanRow(
            fileInput: assignment.fileInput,
            file: file,
            track: selectedTrack,
            changes: changes,
            issueMessage: issueMessage
        )
    }

    private func hasRemoteValue(
        for field: MusicBrainzTagWriteField,
        selectedTrack: MusicBrainzReleaseMatchTrack?
    ) -> Bool {
        !remoteValue(
            for: field,
            selectedTrack: selectedTrack
        )
        .trimmingCharacters(in: .whitespacesAndNewlines)
        .isEmpty
    }

    private func remoteValue(
        for field: MusicBrainzTagWriteField,
        selectedTrack: MusicBrainzReleaseMatchTrack?
    ) -> String {
        guard let selectedTrack else { return "" }

        switch field {
        case .title:
            return selectedTrack.title
        case .artist:
            return selectedTrack.artistCredit.isEmpty ? releaseArtistCredit : selectedTrack.artistCredit
        case .albumArtist:
            return releaseArtistCredit
        case .album:
            return release.title
        case .genre:
            return Self.genreValue(from: release)
        case .trackNumber:
            return isRecordingOnly ? "" : Self.trackNumberText(for: selectedTrack)
        case .trackTotal:
            return isRecordingOnly ? "" : Self.trackTotalText(for: selectedTrack)
        case .discNumber:
            return isRecordingOnly ? "" : Self.discNumberText(for: selectedTrack)
        case .discTotal:
            return isRecordingOnly ? "" : Self.discTotalText(totalMediumCount: totalMediumCount)
        case .releaseDate:
            return release.date
        case .publisher:
            return publisherName
        case .isrc:
            return Self.joinedList(selectedTrack.isrcs)
        case .barcode:
            return release.barcode
        case .musicBrainzAlbumID:
            return release.id
        case .musicBrainzTrackID:
            return selectedTrack.recordingID
        case .musicBrainzReleaseGroupID:
            return release.releaseGroupID
        case .language:
            return release.language
        case .mediaType:
            return selectedTrack.mediumFormat.isEmpty ? Self.releaseMediaType(from: release) : selectedTrack.mediumFormat
        case .releaseType:
            return Self.releaseTypeValue(from: release)
        case .catalogNumber:
            return primaryCatalogNumber
        case .releaseCountry:
            return release.country
        case .composer:
            return recordingRemoteValue(for: .composer, recordingID: selectedTrack.recordingID)
        case .lyricist:
            return recordingRemoteValue(for: .lyricist, recordingID: selectedTrack.recordingID)
        case .producer:
            return recordingRemoteValue(for: .producer, recordingID: selectedTrack.recordingID)
        case .engineer:
            return recordingRemoteValue(for: .engineer, recordingID: selectedTrack.recordingID)
        case .remixer:
            return recordingRemoteValue(for: .remixer, recordingID: selectedTrack.recordingID)
        case .copyright:
            return recordingRemoteValue(for: .copyright, recordingID: selectedTrack.recordingID)
        }
    }

    private func recordingRemoteValue(
        for field: MusicBrainzTagWriteField,
        recordingID: String
    ) -> String {
        guard
            !recordingID.isEmpty,
            let detail = recordingState(for: recordingID).recordingDetail
        else {
            return ""
        }

        return Self.recordingValue(for: field, from: detail)
    }

    private static func recordingValue(
        for field: MusicBrainzTagWriteField,
        from detail: MusicBrainzRecordingDetail
    ) -> String {
        switch field {
        case .composer:
            return relationshipValue(in: detail, matchingAnyOf: ["composer"])
        case .lyricist:
            return relationshipValue(in: detail, matchingAnyOf: ["lyricist", "writer", "text writer"])
        case .producer:
            return relationshipValue(in: detail, containing: "producer")
        case .engineer:
            return relationshipValue(in: detail, containing: "engineer")
        case .remixer:
            return relationshipValue(in: detail, matchingAnyOf: ["remixer", "remix"])
        case .copyright:
            return relationshipValue(in: detail, matchingAnyOf: ["phonographic copyright (℗) by"])
        case .title, .artist, .albumArtist, .album, .genre, .trackNumber, .trackTotal,
             .discNumber, .discTotal,
             .releaseDate, .publisher, .isrc, .barcode, .musicBrainzAlbumID,
             .musicBrainzTrackID, .musicBrainzReleaseGroupID, .language, .mediaType,
             .releaseType, .catalogNumber, .releaseCountry:
            return ""
        }
    }

    private static func relationshipValue(
        in detail: MusicBrainzRecordingDetail,
        matchingAnyOf exactTitles: [String]
    ) -> String {
        let normalizedTitles = Set(exactTitles.map { $0.lowercased() })
        let matches = detail.relationshipGroups
            .filter { normalizedTitles.contains($0.title.lowercased()) }
            .flatMap(\.values)
        return joinedList(matches)
    }

    private static func relationshipValue(
        in detail: MusicBrainzRecordingDetail,
        containing needle: String
    ) -> String {
        let loweredNeedle = needle.lowercased()
        let matches = detail.relationshipGroups
            .filter { $0.title.lowercased().contains(loweredNeedle) }
            .flatMap(\.values)
        return joinedList(matches)
    }

    private static func genreValue(from release: MusicBrainzReleaseDetail) -> String {
        let preferredTerms = release.genres.isEmpty ? release.tags : release.genres
        return joinedList(preferredTerms.map(\.name))
    }

    private static func releaseTypeValue(from release: MusicBrainzReleaseDetail) -> String {
        joinedList([release.releaseGroupPrimaryType] + release.releaseGroupSecondaryTypes)
    }

    private static func releaseMediaType(from release: MusicBrainzReleaseDetail) -> String {
        joinedList(release.media.map(\.format))
    }

    private static func joinedList(_ values: [String]) -> String {
        let normalizedValues = values
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        guard !normalizedValues.isEmpty else { return "" }

        let uniqueValues = (Array(NSOrderedSet(array: normalizedValues)) as? [String]) ?? normalizedValues
        return uniqueValues.joined(separator: ", ")
    }

    private static func changeStatus(localValue: String, remoteValue: String) -> MusicBrainzTaggingFieldChange.Status {
        let normalizedLocal = localValue.trimmingCharacters(in: .whitespacesAndNewlines)
        let normalizedRemote = remoteValue.trimmingCharacters(in: .whitespacesAndNewlines)

        if normalizedLocal.isEmpty && normalizedRemote.isEmpty {
            return .same
        }

        if normalizedLocal.isEmpty {
            return .missingLocal
        }

        if normalizedRemote.isEmpty {
            return .missingRemote
        }

        if normalizedComparisonValue(normalizedLocal) == normalizedComparisonValue(normalizedRemote) {
            return .same
        }

        return .different
    }

    private static func normalizedComparisonValue(_ value: String) -> String {
        value
            .folding(options: [.diacriticInsensitive, .caseInsensitive, .widthInsensitive], locale: .current)
            .split(whereSeparator: { $0.isWhitespace })
            .joined(separator: " ")
    }

    private static func flattenedTracks(
        from release: MusicBrainzReleaseDetail,
        isRecordingOnly: Bool
    ) -> [MusicBrainzReleaseMatchTrack] {
        release.media.enumerated().flatMap { mediumIndex, medium in
            medium.tracks.map { track in
                MusicBrainzReleaseMatchTrack(
                    id: track.id,
                    mediumTitle: medium.title,
                    mediumFormat: medium.format,
                    mediumPosition: isRecordingOnly ? 0 : mediumIndex + 1,
                    mediumTrackCount: isRecordingOnly ? 0 : medium.trackCount,
                    releaseMediumCount: isRecordingOnly ? 0 : max(release.media.count, 1),
                    number: isRecordingOnly ? "" : track.number,
                    title: track.title,
                    artistCredit: track.artistCredit,
                    durationMilliseconds: track.durationMilliseconds,
                    recordingID: track.recordingID,
                    isrcs: track.isrcs
                )
            }
        }
    }

    private static func trackNumberText(for track: MusicBrainzReleaseMatchTrack) -> String {
        guard !track.number.isEmpty else { return "" }
        return numberComponents(track.number).number
    }

    private static func trackTotalText(for track: MusicBrainzReleaseMatchTrack) -> String {
        let explicitTotal = numberComponents(track.number).total
        if !explicitTotal.isEmpty {
            return explicitTotal
        }

        return track.mediumTrackCount > 0 ? String(track.mediumTrackCount) : ""
    }

    private static func discNumberText(for track: MusicBrainzReleaseMatchTrack) -> String {
        guard track.mediumPosition > 0 else { return "" }
        return String(track.mediumPosition)
    }

    private static func discTotalText(totalMediumCount: Int) -> String {
        totalMediumCount > 1 ? String(totalMediumCount) : ""
    }

    private static func numberComponents(_ value: String) -> (number: String, total: String) {
        let parts = value.split(separator: "/", maxSplits: 1, omittingEmptySubsequences: false)
        let number = parts.first.map(String.init)?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let total = parts.count > 1
            ? parts[1].trimmingCharacters(in: .whitespacesAndNewlines)
            : ""
        return (number, total)
    }
}

@MainActor
enum MusicBrainzRecordingWorkbenchPreparation {
    static func prepare(
        for recording: MusicBrainzRecordingDetail,
        selectedFile: MusicBrainzFileSearchInput,
        loadedFiles: [AudioFile],
        browserStore: MusicBrainzBrowserStore,
        fetchReleaseDetail: (MusicBrainzRecordingResult.Release) async throws -> MusicBrainzReleaseDetail
    ) async throws -> MusicBrainzTaggingWorkbenchStore? {
        for releaseSummary in recording.releases {
            try Task.checkCancellation()
            let release: MusicBrainzReleaseDetail
            do {
                release = try await fetchReleaseDetail(releaseSummary)
            } catch is CancellationError {
                throw CancellationError()
            } catch {
                // Scope recoverable per-release lookup failures so later
                // releases and the recording-only fallback remain available.
                continue
            }

            try Task.checkCancellation()
            guard let preview = MusicBrainzTaggingPreviewBuilder.makeSingleTrackPreview(
                file: selectedFile,
                release: release,
                recordingID: recording.id
            ) else {
                continue
            }

            return MusicBrainzTaggingWorkbenchStore(
                release: release,
                preview: preview,
                loadedFiles: loadedFiles,
                browserStore: browserStore,
                isRecordingOnly: false
            )
        }

        try Task.checkCancellation()
        let fallbackRelease = recordingOnlyRelease(for: recording)
        guard let preview = MusicBrainzTaggingPreviewBuilder.makeSingleTrackPreview(
            file: selectedFile,
            release: fallbackRelease,
            recordingID: recording.id
        ) else {
            return nil
        }

        return MusicBrainzTaggingWorkbenchStore(
            release: fallbackRelease,
            preview: preview,
            loadedFiles: loadedFiles,
            browserStore: browserStore,
            isRecordingOnly: true
        )
    }

    static func recordingOnlyRelease(
        for recording: MusicBrainzRecordingDetail
    ) -> MusicBrainzReleaseDetail {
        MusicBrainzReleaseDetail(
            id: "",
            title: "",
            artistCredit: recording.artistCredit,
            date: recording.firstReleaseDate,
            country: "",
            status: "",
            barcode: "",
            packaging: "",
            asin: "",
            quality: "",
            language: "",
            script: "",
            annotation: recording.annotation,
            genres: recording.genres,
            tags: recording.tags,
            releaseGroupTitle: "",
            releaseGroupID: "",
            releaseGroupPrimaryType: "",
            releaseGroupSecondaryTypes: [],
            labels: [],
            media: [
                MusicBrainzReleaseDetail.Medium(
                    id: "recording-only-medium",
                    title: "",
                    format: "",
                    trackCount: 0,
                    discIDs: [],
                    tracks: [
                        MusicBrainzReleaseDetail.Medium.Track(
                            id: recording.id,
                            number: "",
                            title: recording.title,
                            artistCredit: recording.artistCredit,
                            durationMilliseconds: recording.durationMilliseconds,
                            recordingID: recording.id,
                            isrcs: recording.isrcs
                        )
                    ]
                )
            ],
            selectionMatchPreview: nil
        )
    }
}
