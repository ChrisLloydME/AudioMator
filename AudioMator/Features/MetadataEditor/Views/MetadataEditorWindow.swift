import SwiftUI
import AppKit
import Combine
import TagLibAudioMetadata


struct MetadataEditorTarget: Identifiable, Hashable {
    let id: AudioFile.ID
    let url: URL
    let expectedFileFingerprint: AudioFileFingerprint?
    let expectedMetadataVersion: MetadataFileVersion?
    let metadataConflictBaseline: MetadataConflictBaseline?
    /// Retained native MP4 draft-key → field mapping used for display and row
    /// scoping even after `requiringMetadataRefresh()` clears write authority.
    let mp4EditorFieldKeys: [String: MetadataFieldKey]
    let requiresMetadataRefresh: Bool

    init(file: AudioFile) {
        self.id = file.id
        self.url = file.url
        self.expectedFileFingerprint = file.fileFingerprint
        self.expectedMetadataVersion = file.metadataFileVersion
        self.requiresMetadataRefresh = file.requiresMetadataRefreshBeforeWriting
        self.metadataConflictBaseline = file.metadataConflictBaseline
        self.mp4EditorFieldKeys = file.metadataConflictBaseline?.mp4EditorFields.mapValues(\.field) ?? [:]
    }

    nonisolated init(target: MetadataEditorTarget, fingerprint: AudioFileFingerprint, snapshot: MetadataSnapshot) {
        id = target.id
        url = target.url
        expectedFileFingerprint = fingerprint
        expectedMetadataVersion = snapshot.fileVersion
        let baseline = MetadataConflictBaseline(snapshot)
        metadataConflictBaseline = baseline
        mp4EditorFieldKeys = baseline.mp4EditorFields.mapValues(\.field)
        requiresMetadataRefresh = false
    }

    private nonisolated init(
        id: AudioFile.ID,
        url: URL,
        expectedFileFingerprint: AudioFileFingerprint?,
        expectedMetadataVersion: MetadataFileVersion?,
        metadataConflictBaseline: MetadataConflictBaseline?,
        mp4EditorFieldKeys: [String: MetadataFieldKey],
        requiresMetadataRefresh: Bool
    ) {
        self.id = id
        self.url = url
        self.expectedFileFingerprint = expectedFileFingerprint
        self.expectedMetadataVersion = expectedMetadataVersion
        self.metadataConflictBaseline = metadataConflictBaseline
        self.mp4EditorFieldKeys = mp4EditorFieldKeys
        self.requiresMetadataRefresh = requiresMetadataRefresh
    }

    nonisolated func requiringMetadataRefresh() -> MetadataEditorTarget {
        MetadataEditorTarget(
            id: id,
            url: url,
            expectedFileFingerprint: nil,
            expectedMetadataVersion: nil,
            metadataConflictBaseline: nil,
            mp4EditorFieldKeys: mp4EditorFieldKeys,
            requiresMetadataRefresh: true
        )
    }

    nonisolated var isMP4EditorTarget: Bool {
        !mp4EditorFieldKeys.isEmpty
            || AudioFormatSupport.mp4MetadataExtensions.contains(url.pathExtension.lowercased())
    }

    nonisolated var propertyMapFormat: String {
        isMP4EditorTarget ? "mp4" : url.pathExtension.lowercased()
    }

    nonisolated func mp4EditorFieldKey(for draftKey: String) -> MetadataFieldKey? {
        metadataConflictBaseline?.mp4EditorFields[draftKey]?.field ?? mp4EditorFieldKeys[draftKey]
    }

    nonisolated func mp4NativeDraftKey(for field: MetadataFieldKey) -> String? {
        if let key = metadataConflictBaseline?.mp4EditorFields.first(where: { $0.value.field == field })?.key {
            return key
        }
        return mp4EditorFieldKeys.first(where: { $0.value == field })?.key
    }

    nonisolated func requiresInspectorForMP4Pair(_ key: String) -> Bool {
        guard isMP4EditorTarget, key == "TRACKNUMBER" || key == "DISCNUMBER" else { return false }
        let related: Set<MetadataFieldKey> = key == "TRACKNUMBER" ? [.track, .trackTotal] : [.disc, .discTotal]
        let namespace = "----:com.apple.itunes:"
        return metadataConflictBaseline?.structured.mp4Atoms.contains { atom in
            guard atom.key.lowercased().hasPrefix(namespace),
                  let field = MetadataEditorDraftKey.legacyMP4NumberField(
                    for: String(atom.key.dropFirst(namespace.count)).uppercased()
                  ) else { return false }
            return related.contains(field)
        } == true
    }

    nonisolated var fileName: String {
        url.lastPathComponent
    }

    /// The captured reviewed write authority for this editor target. Nil when the
    /// target was not built from a coherent observation (missing tokens, recovery
    /// block, or a stale compatibility target). The raw apply route fails closed
    /// without this value; the model loaded at Apply cannot supply it.
    nonisolated var reviewedTarget: ReviewedMetadataTarget? {
        guard !requiresMetadataRefresh,
              let expectedFileFingerprint,
              let expectedMetadataVersion,
              url.isFileURL else {
            return nil
        }
        return ReviewedMetadataTarget(
            id: id,
            url: url,
            fingerprint: expectedFileFingerprint,
            version: expectedMetadataVersion
        )
    }
}

private struct MetadataTextUtilitiesContext: Identifiable {
    let rowIDs: Set<MetadataEditorRow.ID>

    var id: Set<MetadataEditorRow.ID> { rowIDs }
}

@MainActor
final class MetadataEditorStore: ObservableObject {
    private struct LoadedState {
        let targets: [MetadataEditorTarget]
        let propertyMaps: [AudioFile.ID: RawMetadataValueMap]
        let errorMessage: String?
    }

    @Published private(set) var targets: [MetadataEditorTarget] = []
    @Published private(set) var originalPropertyMaps: [AudioFile.ID: RawMetadataValueMap] = [:]
    @Published private(set) var draftPropertyMaps: [AudioFile.ID: RawMetadataValueMap] = [:]
    @Published private(set) var isLoading: Bool = false
    @Published private(set) var loadErrorMessage: String?
    @Published private(set) var draftActionErrorMessage: String?
    @Published var selectedRowIDs: Set<MetadataEditorRow.ID> = []

    /// Store-owned session identity. A new value is created for every explicit
    /// presentation; completions, closes and load results are accepted only
    /// while their captured identity is still current.
    @Published private(set) var sessionState: MetadataEditorSessionState = .idle
    /// True while a closed applying session is still draining its admitted apply.
    @Published private(set) var isDrainingApply = false
    /// App-owned outcome of the most recent apply, retained even after the window
    /// closed so the operation's real result is never lost with the presentation.
    @Published private(set) var lastApplyOutcome: MetadataEditorApplyOutcome?

    private let metadataPipeline: any AudioMetadataPipeline
    private var loadGeneration: UInt64 = 0
    /// Monotonic counter advanced for every draft mutation and explicit discard.
    private(set) var draftGeneration: UInt64 = 0
    private var currentApplyID: MetadataEditorApplyID?
    private var currentApplyRequest: MetadataEditorApplyRequest?
    private var currentApplyTask: Task<Void, Never>?
    private var currentLoadTask: Task<Void, Never>?
    private var drainingApply: DrainingApply?
    private var isWindowPresented = false
    /// Stale completions from a superseded presentation are counted rather than
    /// applied, so tests can prove suppression without inspecting private state.
    private(set) var suppressedStaleCompletionCount = 0

    private struct DrainingApply {
        let presentationID: MetadataEditorPresentationID
        let applyID: MetadataEditorApplyID
        let request: MetadataEditorApplyRequest
    }

    init(metadataPipeline: any AudioMetadataPipeline) {
        self.metadataPipeline = metadataPipeline
    }

    var currentPresentationID: MetadataEditorPresentationID? {
        sessionState.presentationID
    }

    var isApplying: Bool {
        sessionState.isApplying
    }

    /// A closed apply session cannot admit a second raw write until it drains.
    var applyBlockedByDraining: Bool {
        isDrainingApply
    }

    var canStartApply: Bool {
        guard case .ready = sessionState else { return false }
        return isEditable && !isDrainingApply
    }

    var currentTargetIDs: [AudioFile.ID] {
        targets.map(\.id)
    }

    var hasUnsavedChanges: Bool {
        draftPropertyMaps != originalPropertyMaps
    }

    var pendingTargets: [MetadataEditorTarget] {
        targets.filter { target in
            draftPropertyMaps[target.id] != originalPropertyMaps[target.id]
        }
    }

    var isEditable: Bool {
        !isLoading &&
        loadErrorMessage == nil &&
        !targets.isEmpty &&
        originalPropertyMaps.count == targets.count
    }

    fileprivate var selectedTextRowIDs: Set<MetadataEditorRow.ID> {
        Set(rows.filter { selectedRowIDs.contains($0.id) && $0.supportsTextUtilities }.map(\.id))
    }

    fileprivate var canDeleteSelectedRows: Bool {
        !selectedRowIDs.isEmpty && !rows.contains {
            selectedRowIDs.contains($0.id) && ($0.requiresInspectorForPair || $0.isBlockedMixedCaseMP4Freeform)
        }
    }

    var rows: [MetadataEditorRow] {
        MetadataEditorDraftRows.makeRows(
            targets: targets,
            draftPropertyMaps: draftPropertyMaps,
            originalPropertyMaps: originalPropertyMaps
        )
    }

    var selectionSummaryText: String {
        if targets.count == 1, let target = targets.first {
            return target.fileName
        }

        return "\(targets.count) selected files"
    }

    var selectionDetailText: String {
        if targets.count == 1, let target = targets.first {
            return target.url.path
        }

        return L10n.string("Rows with different storage rules are shown separately. Each edit applies to the files covered by its row.")
    }

    /// Compatibility entry point used by the window before the main-window
    /// integration adopts `openDecision(for:)`. It always starts a fresh
    /// presentation; callers that must preserve a live draft go through
    /// `openDecision(for:)`/`discardAndOpen` first.
    func present(targetFiles: [AudioFile]) {
        presentNew(targetFiles: targetFiles)
    }

    /// Starts a fresh presentation for `targetFiles` without consulting the
    /// current session. The caller owns any required discard confirmation.
    @discardableResult
    func presentNew(targetFiles: [AudioFile]) -> MetadataEditorPresentationID {
        let presentationID = MetadataEditorPresentationID()
        startPresentation(targetFiles: targetFiles, presentationID: presentationID)
        return presentationID
    }

    private func startPresentation(
        targetFiles: [AudioFile],
        presentationID: MetadataEditorPresentationID
    ) {
        currentLoadTask?.cancel()
        currentLoadTask = nil
        let capturedTargets = targetFiles.map(MetadataEditorTarget.init(file:))
        loadGeneration &+= 1
        draftGeneration &+= 1
        let loadContext = MetadataEditorLoadContext(
            presentationID: presentationID,
            loadGeneration: loadGeneration
        )

        targets = capturedTargets
        originalPropertyMaps = [:]
        draftPropertyMaps = [:]
        loadErrorMessage = nil
        draftActionErrorMessage = nil
        selectedRowIDs = []
        isLoading = true
        sessionState = .loading(presentationID: presentationID, loadGeneration: loadGeneration)
        let metadataPipeline = self.metadataPipeline

        currentLoadTask = Task.detached(priority: .userInitiated) { [weak self, capturedTargets, loadContext, metadataPipeline] in
            let loadedState = Self.loadState(for: capturedTargets, metadataPipeline: metadataPipeline)
            guard !Task.isCancelled else { return }

            await MainActor.run { [weak self] in
                guard let self,
                      !Task.isCancelled,
                      self.currentPresentationID == loadContext.presentationID,
                      case .loading(_, let activeGeneration) = self.sessionState,
                      activeGeneration == loadContext.loadGeneration else { return }
                self.currentLoadTask = nil
                self.targets = loadedState.targets
                self.originalPropertyMaps = loadedState.propertyMaps
                self.draftPropertyMaps = loadedState.propertyMaps
                self.loadErrorMessage = loadedState.errorMessage
                self.isLoading = false
                self.sessionState = .ready(presentationID: loadContext.presentationID)
                if loadedState.errorMessage == nil {
                    self.realignSelection(preferred: nil)
                } else {
                    self.selectedRowIDs = []
                }
            }
        }
    }

    /// The document controller observes the window being on screen. Repeated
    /// opens are driven by `openDecision(for:)`.
    func windowDidAppear() {
        isWindowPresented = true
    }

    /// Explicit close ownership. The Metadata Editor window calls this (via its
    /// close observer) instead of resetting draft state from a generic
    /// `onDisappear`.
    ///
    /// - Idle/ready/loading close is the documented deliberate discard.
    /// - Close during an apply cancels precommit work, retains an app-owned
    ///   outcome for any admitted write, and leaves the apply draining. The
    ///   presented session ends; a reopened window may load new data but cannot
    ///   start another apply until the drain finishes.
    /// - A close notification carrying a superseded presentation identity is
    ///   ignored so it cannot clear a newer session.
    func windowWillClose(presentationID: MetadataEditorPresentationID?) {
        guard let presentationID,
              currentPresentationID == presentationID else { return }
        isWindowPresented = false

        if case .applying(let applyingPresentationID, let applyID) = sessionState,
           let request = currentApplyRequest {
            currentApplyTask?.cancel()
            currentApplyTask = nil
            currentApplyRequest = nil
            currentApplyID = nil
            drainingApply = DrainingApply(
                presentationID: applyingPresentationID,
                applyID: applyID,
                request: request
            )
            isDrainingApply = true
        }
        endPresentedSession()
    }

    /// Explicit Cancel/close when no apply is in flight. Discards the live draft.
    func cancelAndClose() {
        guard !sessionState.isApplying else { return }
        isWindowPresented = false
        endPresentedSession()
    }

    private func endPresentedSession() {
        // Cancel and invalidate any detached load or late completion for this presentation.
        currentLoadTask?.cancel()
        currentLoadTask = nil
        loadGeneration &+= 1
        draftGeneration &+= 1
        sessionState = .idle
        targets = []
        originalPropertyMaps = [:]
        draftPropertyMaps = [:]
        loadErrorMessage = nil
        draftActionErrorMessage = nil
        isLoading = false
        selectedRowIDs = []
        currentApplyID = nil
        currentApplyRequest = nil
        currentApplyTask = nil
    }

    /// What the main window should do for a requested Metadata Editor open.
    ///
    /// A watch-prune or other passive publication never calls this; it only
    /// decides an explicit user open. The store never resets itself here.
    func openDecision(for targetIDs: [AudioFile.ID]) -> MetadataEditorOpenDecision {
        guard let presentationID = currentPresentationID else {
            if let drainingApply {
                return .presentWhileDraining(presentationID: drainingApply.presentationID)
            }
            return .presentNew
        }

        let requestedIDs = Set(targetIDs)
        switch sessionState {
        case .idle:
            if let drainingApply {
                return .presentWhileDraining(presentationID: drainingApply.presentationID)
            }
            return .presentNew
        case .loading:
            return requestedIDs == Set(currentTargetIDs)
                ? .focusExisting(presentationID: presentationID)
                : (isDrainingApply
                    ? .presentWhileDraining(presentationID: presentationID)
                    : .presentNew)
        case .applying:
            // The window is presented whenever a session is loading/ready/applying;
            // a closed window ends the presented session. Focus rather than reset.
            return .focusExisting(presentationID: presentationID)
        case .ready:
            if requestedIDs == Set(currentTargetIDs) {
                return .focusExisting(presentationID: presentationID)
            }
            if isWindowPresented, hasUnsavedChanges {
                return .confirmDiscardAndOpen(presentationID: presentationID)
            }
            return .presentNew
        }
    }

    /// Deliberate discard-and-open for a confirmed different-target request.
    /// Revalidation against `sessionID` means a stale confirmation cannot discard
    /// a newer draft.
    @discardableResult
    func discardAndOpen(
        targetFiles: [AudioFile],
        sessionID: MetadataEditorPresentationID
    ) -> Bool {
        guard currentPresentationID == sessionID,
              case .ready = sessionState else { return false }
        endPresentedSession()
        presentNew(targetFiles: targetFiles)
        return true
    }

    func discardChanges() {
        draftPropertyMaps = originalPropertyMaps
        draftActionErrorMessage = nil
        draftGeneration &+= 1
        realignSelection(preferred: nil)
    }

    /// Compatibility seam for direct apply callers and existing integration tests.
    /// The editor window itself completes applies through `startApply()` /
    /// `completeApply(_:)`, which is scoped to the captured session and targets.
    func recordAppliedTargets(_ targetIDs: Set<AudioFile.ID>) {
        guard !targetIDs.isEmpty else { return }

        targets.removeAll { targetIDs.contains($0.id) }
        for targetID in targetIDs {
            originalPropertyMaps.removeValue(forKey: targetID)
            draftPropertyMaps.removeValue(forKey: targetID)
        }
        draftActionErrorMessage = nil
        realignSelection(preferred: nil)
    }

    // MARK: - Apply session lifecycle

    /// Captures the exact targets, baselines and raw value arrays that Done may
    /// write. Returns nil unless the store is ready, loaded, dirty and not
    /// draining, or when no target has a key-level change.
    func startApply() -> MetadataEditorApplyRequest? {
        guard case .ready(let presentationID) = sessionState,
              !isDrainingApply,
              isEditable,
              hasUnsavedChanges else { return nil }

        let capturedPendingTargets = pendingTargets
        let changes = MetadataEditorDraftChanges.changes(
            original: originalPropertyMaps,
            draft: draftPropertyMaps,
            targetIDs: capturedPendingTargets.map(\.id)
        )
        guard !changes.isEmpty else { return nil }

        var submittedOriginalMaps: [AudioFile.ID: RawMetadataValueMap] = [:]
        var submittedDraftMaps: [AudioFile.ID: RawMetadataValueMap] = [:]
        for target in capturedPendingTargets {
            if let original = originalPropertyMaps[target.id] {
                submittedOriginalMaps[target.id] = original
            }
            if let draft = draftPropertyMaps[target.id] {
                submittedDraftMaps[target.id] = draft
            }
        }

        let applyID = MetadataEditorApplyID()
        let request = MetadataEditorApplyRequest(
            presentationID: presentationID,
            applyID: applyID,
            targets: targets,
            pendingTargets: capturedPendingTargets,
            submittedOriginalPropertyMaps: submittedOriginalMaps,
            submittedPropertyMaps: submittedDraftMaps,
            pendingChanges: changes,
            draftGeneration: draftGeneration
        )
        currentApplyID = applyID
        currentApplyRequest = request
        draftActionErrorMessage = nil
        sessionState = .applying(presentationID: presentationID, applyID: applyID)
        return request
    }

    /// The window stores the task so an explicit close can cancel unstarted work.
    func attachApplyTask(_ task: Task<Void, Never>) {
        guard sessionState.isApplying else {
            task.cancel()
            return
        }
        currentApplyTask = task
    }

    /// Maps the raw apply result onto the request it belongs to. This is the
    /// store-side adapter until AudioViewModel exposes a session-scoped outcome.
    func makeApplyOutcome(
        from result: RawMetadataApplyResult,
        for request: MetadataEditorApplyRequest,
        wasCancelled: Bool = false
    ) -> MetadataEditorApplyOutcome {
        MetadataEditorApplyOutcome(
            presentationID: request.presentationID,
            applyID: request.applyID,
            succeededTargetIDs: result.succeededTargetIDs,
            failedTargetIDs: result.failedTargetIDs,
            didApplyAllChanges: result.didApplyAllChanges,
            wasCancelled: wasCancelled
        )
    }

    /// Accepts an apply outcome only for the session/apply that started it.
    ///
    /// Successful targets are removed only when the current customer-facing
    /// target still equals the captured target (ID, URL, expected revision and
    /// baseline). Failures keep their original property maps and live intent. A
    /// completion that belongs to a closed/draining session is recorded as the
    /// app-owned outcome but can never mutate a newer presentation.
    @discardableResult
    func completeApply(_ outcome: MetadataEditorApplyOutcome) -> MetadataEditorApplyCompletion {
        if let drainingApply,
           outcome.presentationID == drainingApply.presentationID,
           outcome.applyID == drainingApply.applyID {
            lastApplyOutcome = outcome
            self.drainingApply = nil
            isDrainingApply = false
            return .sessionClosed
        }

        guard case .applying(let presentationID, let applyID) = sessionState,
              outcome.presentationID == presentationID,
              outcome.applyID == applyID,
              let request = currentApplyRequest else {
            suppressedStaleCompletionCount &+= 1
            return .sessionClosed
        }

        lastApplyOutcome = outcome
        removeCapturedSuccessfulTargets(
            outcome.succeededTargetIDs,
            capturedTargets: request.pendingTargets,
            submittedDraftPropertyMaps: request.submittedPropertyMaps,
            refreshedTargetsByID: outcome.refreshedTargetsByID
        )
        let hasNewerDraftEdits = draftGeneration != request.draftGeneration
        currentApplyID = nil
        currentApplyRequest = nil
        currentApplyTask = nil
        sessionState = .ready(presentationID: presentationID)

        if outcome.didApplyAllChanges && !hasNewerDraftEdits {
            return .dismiss
        }
        return .remainReady
    }

    private func removeCapturedSuccessfulTargets(
        _ succeededTargetIDs: Set<AudioFile.ID>,
        capturedTargets: [MetadataEditorTarget],
        submittedDraftPropertyMaps: [AudioFile.ID: RawMetadataValueMap],
        refreshedTargetsByID: [AudioFile.ID: MetadataEditorTarget]
    ) {
        guard !succeededTargetIDs.isEmpty else { return }

        var capturedByID: [AudioFile.ID: MetadataEditorTarget] = [:]
        capturedByID.reserveCapacity(capturedTargets.count)
        for target in capturedTargets where capturedByID[target.id] == nil {
            capturedByID[target.id] = target
        }

        var retainedTargets: [MetadataEditorTarget] = []
        retainedTargets.reserveCapacity(targets.count)
        var removedAny = false

        for target in targets {
            let targetID = target.id
            guard succeededTargetIDs.contains(targetID),
                  let capturedTarget = capturedByID[targetID],
                  target == capturedTarget else {
                retainedTargets.append(target)
                continue
            }

            if let submittedMap = submittedDraftPropertyMaps[targetID],
               let liveDraft = draftPropertyMaps[targetID],
               liveDraft != submittedMap {
                // Newer draft edits were staged after capture: preserve the target
                // and live draft, rebasing both the baseline map and reviewed disk
                // tokens onto the freshly reloaded post-write observation so a
                // follow-up Apply passes baseline/revision verification.
                if let refreshedTarget = refreshedTargetsByID[targetID],
                   let refreshedBaseline = refreshedTarget.metadataConflictBaseline?.editorValues {
                    retainedTargets.append(refreshedTarget)
                    originalPropertyMaps[targetID] = refreshedBaseline
                    draftPropertyMaps[targetID] = Self.rebasedRetainedDraftMap(
                        liveDraft: liveDraft,
                        submittedMap: submittedMap,
                        refreshedBaseline: refreshedBaseline
                    )
                } else if capturedTarget.reviewedTarget != nil {
                    // Real observed target succeeded without a fresh post-write
                    // reload: clear stale write authority so follow-up saves fail
                    // closed with reload guidance instead of reusing pre-write tokens.
                    retainedTargets.append(capturedTarget.requiringMetadataRefresh())
                    originalPropertyMaps[targetID] = submittedMap
                } else {
                    retainedTargets.append(target)
                    originalPropertyMaps[targetID] = submittedMap
                }
                continue
            }

            originalPropertyMaps.removeValue(forKey: targetID)
            draftPropertyMaps.removeValue(forKey: targetID)
            removedAny = true
        }

        targets = retainedTargets
        if removedAny {
            realignSelection(preferred: nil)
        }
    }

    private nonisolated static func rebasedRetainedDraftMap(
        liveDraft: RawMetadataValueMap,
        submittedMap: RawMetadataValueMap,
        refreshedBaseline: RawMetadataValueMap
    ) -> RawMetadataValueMap {
        var rebased = refreshedBaseline
        let allKeys = Set(liveDraft.keys).union(submittedMap.keys)
        for key in allKeys {
            let liveValue = liveDraft[key]
            let submittedValue = submittedMap[key]
            if liveValue != submittedValue {
                rebased[key] = liveValue
            }
        }
        return rebased
    }

    func makeAddFieldContext() -> MetadataFieldEditorContext? {
        guard isEditable,
              case .ready(let presentationID) = sessionState else { return nil }

        return MetadataFieldEditorContext(
            mode: .add,
            key: nil,
            values: [],
            targetIDs: targets.map(\.id),
            beforeValuesByTarget: [:],
            selectedValueIndex: nil,
            isMixed: false,
            presentationID: presentationID,
            draftGeneration: draftGeneration,
            emptyStartReason: .newField,
            targets: targets
        )
    }

    func makeEditFieldContext() -> MetadataFieldEditorContext? {
        guard isEditable,
              case .ready(let presentationID) = sessionState,
              selectedRowIDs.count == 1,
              let row = rows.first(where: { selectedRowIDs.contains($0.id) }) else { return nil }

        let fieldTargets = targets.filter { row.targetIDs.contains($0.id) }
        guard !fieldTargets.isEmpty else { return nil }
        let beforeValues = Dictionary(uniqueKeysWithValues: fieldTargets.map {
            ($0.id, draftPropertyMaps[$0.id]?[row.key])
        })
        let values = row.isMixed ? [] : (draftPropertyMaps[fieldTargets[0].id]?[row.key] ?? [])
        let emptyReason: MetadataFieldEmptyStartReason?
        if row.isMixed {
            emptyReason = .mixedSelection
        } else {
            emptyReason = values.isEmpty ? .existingEmptyArray : nil
        }

        return MetadataFieldEditorContext(
            mode: .edit,
            key: row.key,
            values: values,
            targetIDs: targets.map(\.id),
            beforeValuesByTarget: beforeValues,
            selectedValueIndex: values.isEmpty ? nil : 0,
            isMixed: row.isMixed,
            presentationID: presentationID,
            draftGeneration: draftGeneration,
            displayName: row.displayName,
            emptyStartReason: emptyReason,
            targets: fieldTargets,
            rowID: row.id,
            requiresInspectorForPair: row.requiresInspectorForPair,
            isBlockedMixedCaseMP4Freeform: row.isBlockedMixedCaseMP4Freeform
        )
    }

    func commitFieldEntry(
        _ context: MetadataFieldEditorContext,
        typedKey: String,
        values: [String]
    ) -> MetadataFieldCommitOutcome {
        guard isEditable,
              case .ready(let presentationID) = sessionState else {
            return .rejected(.staleDraft)
        }
        guard context.presentationID == presentationID,
              context.targetIDs == targets.map(\.id),
              context.draftGeneration == draftGeneration else {
            return .rejected(.staleDraft)
        }

        switch context.mode {
        case .add:
            return addField(key: typedKey, values: values)
        case .edit:
            guard let rowID = context.rowID, let row = rows.first(where: { $0.id == rowID }),
                  row.targetIDs == Set(context.beforeValuesByTarget.keys) else { return .rejected(.staleDraft) }
            for (targetID, beforeValues) in context.beforeValuesByTarget {
                guard draftPropertyMaps[targetID]?[row.key] == beforeValues else { return .rejected(.staleDraft) }
            }
            // A same-value save of a uniform edit (including an empty array) may
            // dismiss as a no-op; it must not create a draft change.
            if !context.isMixed, values == context.values {
                return .noChange
            }
            guard !values.isEmpty else { return .rejected(.emptyValueList) }
            let destinations = targets.filter { row.targetIDs.contains($0.id) }.map { ($0, row.key) }
            return stageValues(values, for: destinations, selecting: row.id)
        }
    }

    func addField(key: String, values: [String]) -> MetadataFieldCommitOutcome {
        guard isEditable else { return .rejected(.staleDraft) }
        guard !key.contains("\0") else { return .rejected(.emptyKey) }
        let rawKey = Self.normalizedFieldKey(key)
        guard !rawKey.isEmpty, !rawKey.contains("\0") else { return .rejected(.emptyKey) }
        guard !values.isEmpty else { return .rejected(.emptyValueList) }

        let field = MetadataFieldRegistry.schema(forPropertyMapKey: rawKey)?.key
        if let field,
           targets.contains(where: \.isMP4EditorTarget) {
            switch field {
            case .grouping:
                return .rejected(.mp4GroupingRequiresInspector)
            case .trackTotal, .discTotal:
                return .rejected(.mp4PairedTotalRequiresCombinedNumber(field))
            default:
                break
            }
        }

        let destinations = targets.map { target in
            let key: String
            if let field, let nativeKey = target.mp4NativeDraftKey(for: field) {
                key = nativeKey
            } else if let field, !target.mp4EditorFieldKeys.isEmpty,
                      let storage = MetadataEditorDraftKey.MP4StorageKey(mp4CanonicalField: field) {
                key = storage.draftKey
            } else if let field, target.isMP4EditorTarget,
                      let mp4PropertyKey = MetadataEditorDraftKey.canonicalMP4PropertyMapKey(for: field) {
                key = mp4PropertyKey
            } else {
                key = rawKey
            }
            return (target, key)
        }
        let preferredTarget = destinations.first { MetadataEditorDraftKey.atomKey(for: $0.1) != nil }
            ?? destinations.first
        let preferredRow = preferredTarget.map { MetadataEditorDraftRows.rowID(for: $0.1, target: $0.0) }
        return stageValues(values, for: destinations, selecting: preferredRow)
    }

    private func stageValues(
        _ values: [String],
        for destinations: [(target: MetadataEditorTarget, key: String)],
        selecting preferredRow: MetadataEditorRow.ID?
    ) -> MetadataFieldCommitOutcome {
        var replacements: [(id: AudioFile.ID, key: String, values: [String])] = []
        for (target, key) in destinations {
            let existing = draftPropertyMaps[target.id]?[key]
            let replacement: [String]
            if let storage = MetadataEditorDraftKey.MP4StorageKey(draftKey: key) {
                guard MetadataEditorDraftKey.patchValue(for: storage.field, values: values) != nil else {
                    return .rejected(.invalidNativeValue(storage.field))
                }
                replacement = values
            } else if let field = target.mp4EditorFieldKey(for: key) {
                guard MetadataEditorDraftKey.patchValue(for: field, values: values) != nil else {
                    return .rejected(.invalidNativeValue(field))
                }
                replacement = values
            } else if target.isMP4EditorTarget, let rule = MetadataEditorDraftKey.mp4RawRule(for: key) {
                if case .legacyNumbering(let field) = rule {
                    if field == .trackTotal || field == .discTotal {
                        return .rejected(.mp4PairedTotalRequiresCombinedNumber(field))
                    }
                    return .rejected(.mp4LegacyNumberingRequiresInspector)
                }
                if target.requiresInspectorForMP4Pair(key) {
                    return .rejected(.mp4LegacyNumberingRequiresInspector)
                }
                guard let valid = rule.replacement(values, before: existing) else {
                    return .rejected(.invalidMP4RawValue(rule))
                }
                replacement = valid
            } else {
                replacement = values
            }
            if existing != replacement {
                replacements.append((target.id, key, replacement))
            }
        }

        guard !replacements.isEmpty else { return .noChange }

        var candidateDrafts = draftPropertyMaps
        var affectedTargetIDs: Set<AudioFile.ID> = []
        for (id, key, values) in replacements {
            candidateDrafts[id, default: [:]][key] = values
            affectedTargetIDs.insert(id)
        }
        for target in targets where affectedTargetIDs.contains(target.id) && !target.mp4EditorFieldKeys.isEmpty {
            let plan = MetadataEditorDraftKey.planMP4Write(
                original: originalPropertyMaps[target.id] ?? [:],
                submitted: candidateDrafts[target.id] ?? [:],
                mp4EditorFieldKeys: target.mp4EditorFieldKeys,
                reviewedMP4Atoms: target.metadataConflictBaseline?.structured.mp4Atoms,
                requiresInspectorForPair: { target.requiresInspectorForMP4Pair($0) }
            )
            if case .rejected(let rejection) = plan {
                return .rejected(Self.commitRejection(from: rejection))
            }
        }

        draftPropertyMaps = candidateDrafts
        draftActionErrorMessage = nil
        draftGeneration &+= 1
        if let preferredRow {
            selectedRowIDs = [preferredRow]
        }
        realignSelection(preferred: preferredRow)
        return .applied
    }

    private static func commitRejection(
        from rejection: MetadataEditorDraftKey.MP4WriteRejection
    ) -> MetadataFieldCommitRejection {
        switch rejection {
        case .mixedCaseCollidingFreeformUnavailable(let atomKey):
            return .mp4MixedCaseFreeformBlocked(atomKey: atomKey)
        case .semanticWriteCannotPreserveWhitespace(let field):
            return .mp4SemanticWriteCannotPreserveWhitespace(field)
        case .semanticWriteWouldModifyExistingAtom(let field, let atomKey):
            return .mp4SemanticWriteWouldModifyExistingAtom(field: field, atomKey: atomKey)
        case .invalidSemanticValue(let field):
            return .invalidNativeValue(field)
        case .cannotCombineCollidingFieldWithRawEdit(let keys):
            return .mp4CannotCombineCollidingEditWithRawKeys(keys)
        case .invalidDraftKey:
            return .staleDraft
        }
    }

    /// Captures a text-transform preview over exact value arrays. Each result is
    /// computed once from the captured before-values; the returned preview is the
    /// same value used for display, counts, button eligibility and Apply.
    func makeTextUtilityPreview(
        pipeline: TextEditPipeline,
        rowIDs: Set<MetadataEditorRow.ID>,
        context: TextEditPipelineContext = .default
    ) -> MetadataTextUtilityPreview? {
        guard isEditable,
              !isApplying,
              case .ready(let presentationID) = sessionState,
              !rowIDs.isEmpty else { return nil }

        let selectedRows = rows.filter { rowIDs.contains($0.id) && $0.supportsTextUtilities }
        let previewRows = targets.flatMap { target in
            selectedRows.compactMap { row -> MetadataTextUtilityPreviewRow? in
                guard row.targetIDs.contains(target.id), let beforeValues = draftPropertyMaps[target.id]?[row.key] else {
                    return nil
                }
                return MetadataTextUtilityPreviewRow(
                    targetID: target.id,
                    fileName: target.fileName,
                    fieldKey: row.key,
                    beforeValues: beforeValues,
                    afterValues: pipeline.applying(to: beforeValues, context: context)
                )
            }
        }

        return MetadataTextUtilityPreview(
            presentationID: presentationID,
            draftGeneration: draftGeneration,
            targetIDs: targets.map(\.id),
            rows: previewRows
        )
    }

    /// Applies exactly the arrays one captured preview showed after verifying its
    /// session, target set, draft generation and every row's before-values.
    /// Missing fields stay missing and no key is ever inserted or removed.
    ///
    /// Identity checks run before availability: a preview captured from a
    /// superseded presentation, or one whose target set/generation changed, is
    /// stale even when the current session is no longer editable (for example a
    /// target was removed or a new presentation is loading). Reporting those cases
    /// as merely unavailable would hide a stale preview from the sheet's stale
    /// handling without weakening any array guard.
    func applyTextUtilityPreview(
        _ preview: MetadataTextUtilityPreview
    ) -> MetadataTextUtilityApplyOutcome {
        guard currentPresentationID == preview.presentationID,
              preview.targetIDs == targets.map(\.id),
              preview.draftGeneration == draftGeneration else {
            return .stale
        }
        guard isEditable,
              !isApplying,
              case .ready = sessionState else {
            return .unavailable
        }

        for row in preview.rows {
            guard let currentValues = draftPropertyMaps[row.targetID]?[row.fieldKey],
                  currentValues == row.beforeValues else {
                return .stale
            }
        }

        let changedRows = preview.changedRows
        guard !changedRows.isEmpty else { return .noChanges }

        var candidateDrafts = draftPropertyMaps
        var affectedTargetIDs: Set<AudioFile.ID> = []
        for row in changedRows {
            guard var propertyMap = candidateDrafts[row.targetID],
                  propertyMap[row.fieldKey] != nil else { return .stale }
            propertyMap[row.fieldKey] = row.afterValues
            candidateDrafts[row.targetID] = propertyMap
            affectedTargetIDs.insert(row.targetID)
        }

        for target in targets where affectedTargetIDs.contains(target.id) && !target.mp4EditorFieldKeys.isEmpty {
            let plan = MetadataEditorDraftKey.planMP4Write(
                original: originalPropertyMaps[target.id] ?? [:],
                submitted: candidateDrafts[target.id] ?? [:],
                mp4EditorFieldKeys: target.mp4EditorFieldKeys,
                reviewedMP4Atoms: target.metadataConflictBaseline?.structured.mp4Atoms,
                requiresInspectorForPair: { target.requiresInspectorForMP4Pair($0) }
            )
            if case .rejected(let rejection) = plan {
                return .rejected(Self.textUtilityRejectionMessage(rejection, target: target))
            }
        }

        draftPropertyMaps = candidateDrafts
        draftActionErrorMessage = nil
        draftGeneration &+= 1
        return .applied(changeCount: changedRows.count)
    }

    private static func textUtilityRejectionMessage(
        _ rejection: MetadataEditorDraftKey.MP4WriteRejection,
        target: MetadataEditorTarget
    ) -> String {
        switch rejection {
        case .mixedCaseCollidingFreeformUnavailable(let atomKey):
            return String(localized: "“\(atomKey)” can’t be edited while another Year/Date or Content Group/Grouping tag exists in this MP4 file.")
        case .semanticWriteCannotPreserveWhitespace(let field):
            let name = MetadataFieldGuide.displayName(for: field)
            return String(localized: "Saving \(name) on this MP4 file can’t preserve leading or trailing spaces.")
        case .semanticWriteWouldModifyExistingAtom(let field, let atomKey):
            let name = MetadataFieldGuide.displayName(for: field)
            return String(localized: "Saving \(name) on this MP4 file isn’t supported while both “\(atomKey)” and another Year/Date or Content Group/Grouping tag are present, because saving \(name) would remove “\(atomKey)”.")
        case .invalidSemanticValue(let field):
            let name = MetadataFieldGuide.displayName(for: field)
            return String(localized: "This transform produces an empty or unsupported value for \(name).")
        case .cannotCombineCollidingFieldWithRawEdit(let keys):
            let labels = ListFormatter.localizedString(byJoining: keys.map {
                MetadataEditorDraftRows.displayName(for: $0, targets: [target])
            })
            return String(localized: "On this MP4 file, changes to Year/Date or Content Group/Grouping can’t be saved in the same step as \(labels).")
        case .invalidDraftKey:
            return L10n.string("The values changed. Review the updated preview and apply again.")
        }
    }

    @discardableResult
    func deleteSelectedField() -> MetadataFieldCommitOutcome {
        deleteRows(selectedRowIDs)
    }

    @discardableResult
    func deleteRows(_ rowIDs: Set<MetadataEditorRow.ID>) -> MetadataFieldCommitOutcome {
        guard isEditable,
              case .ready = sessionState else {
            return .rejected(.staleDraft)
        }
        guard !rowIDs.isEmpty else { return .noChange }

        let selectedRows = rows.filter { rowIDs.contains($0.id) }
        if selectedRows.contains(where: \.requiresInspectorForPair) {
            draftActionErrorMessage = String(localized: "These MP4 files contain legacy numbering tags. Edit or clear the number and total in the Inspector so they are saved together.")
            return .rejected(.mp4LegacyNumberingRequiresInspector)
        }
        if let blocked = selectedRows.first(where: \.isBlockedMixedCaseMP4Freeform) {
            let atomKey = MetadataEditorDraftKey.storageKey(for: blocked.key)
            draftActionErrorMessage = String(localized: "“\(atomKey)” can’t be edited or removed while another Year/Date or Content Group/Grouping tag exists in this MP4 file.")
            return .rejected(.mp4MixedCaseFreeformBlocked(atomKey: atomKey))
        }

        var candidateDrafts = draftPropertyMaps
        var affectedTargetIDs: Set<AudioFile.ID> = []
        var didRemove = false
        for row in selectedRows {
            for targetID in row.targetIDs {
                if candidateDrafts[targetID]?.removeValue(forKey: row.key) != nil {
                    didRemove = true
                    affectedTargetIDs.insert(targetID)
                }
            }
        }

        guard didRemove else {
            draftActionErrorMessage = nil
            return .noChange
        }

        for target in targets where affectedTargetIDs.contains(target.id) && !target.mp4EditorFieldKeys.isEmpty {
            let plan = MetadataEditorDraftKey.planMP4Write(
                original: originalPropertyMaps[target.id] ?? [:],
                submitted: candidateDrafts[target.id] ?? [:],
                mp4EditorFieldKeys: target.mp4EditorFieldKeys,
                reviewedMP4Atoms: target.metadataConflictBaseline?.structured.mp4Atoms,
                requiresInspectorForPair: { target.requiresInspectorForMP4Pair($0) }
            )
            if case .rejected(let rejection) = plan {
                draftActionErrorMessage = Self.deleteRejectionMessage(rejection, target: target)
                return .rejected(Self.commitRejection(from: rejection))
            }
        }

        draftPropertyMaps = candidateDrafts
        draftActionErrorMessage = nil
        draftGeneration &+= 1
        realignSelection(preferred: nil)
        return .applied
    }

    private static func deleteRejectionMessage(
        _ rejection: MetadataEditorDraftKey.MP4WriteRejection,
        target: MetadataEditorTarget
    ) -> String {
        switch rejection {
        case .mixedCaseCollidingFreeformUnavailable(let atomKey):
            return String(localized: "“\(atomKey)” can’t be edited or removed while another Year/Date or Content Group/Grouping tag exists in this MP4 file.")
        case .semanticWriteCannotPreserveWhitespace(let field):
            let name = MetadataFieldGuide.displayName(for: field)
            return String(localized: "Saving \(name) on this MP4 file can’t preserve leading or trailing spaces. Remove the extra spaces before deleting another field.")
        case .semanticWriteWouldModifyExistingAtom(let field, let atomKey):
            let name = MetadataFieldGuide.displayName(for: field)
            return String(localized: "Saving \(name) on this MP4 file isn’t supported while both “\(atomKey)” and another Year/Date or Content Group/Grouping tag are present, because saving \(name) would remove “\(atomKey)”.")
        case .invalidSemanticValue(let field):
            let name = MetadataFieldGuide.displayName(for: field)
            return String(localized: "The staged value for \(name) can’t be combined with this deletion.")
        case .cannotCombineCollidingFieldWithRawEdit(let keys):
            let labels = ListFormatter.localizedString(byJoining: keys.map {
                MetadataEditorDraftRows.displayName(for: $0, targets: [target])
            })
            return String(localized: "On this MP4 file, changes to Year/Date or Content Group/Grouping can’t be saved in the same step as \(labels). Save one change first, then apply the other.")
        case .invalidDraftKey:
            return L10n.string("The editor changed before this field could be deleted. Review the current fields and try again.")
        }
    }

    private func realignSelection(preferred: MetadataEditorRow.ID?) {
        selectedRowIDs = MetadataEditorDraftRows.realignedSelection(
            currentSelection: selectedRowIDs,
            preferred: preferred,
            rows: rows
        )
    }

    nonisolated private static func loadState(
        for targets: [MetadataEditorTarget],
        metadataPipeline: any AudioMetadataPipeline
    ) -> LoadedState {
        var propertyMaps: [AudioFile.ID: RawMetadataValueMap] = [:]
        var failures: [String] = []
        var loadedTargets: [MetadataEditorTarget] = []

        for target in targets {
            if Task.isCancelled {
                break
            }
            do {
                if let original = target.metadataConflictBaseline, let fingerprint = target.expectedFileFingerprint {
                    guard !target.requiresMetadataRefresh else { throw TagLibManagerError.fileChanged }
                    let snapshot = try MetadataConflictResolver.currentSnapshot(
                        pipeline: metadataPipeline, url: target.url, originalFingerprint: fingerprint,
                        originalVersion: target.expectedMetadataVersion, original: original
                    )
                    if Task.isCancelled {
                        break
                    }
                    let currentFingerprint = try AudioFileFingerprint.capture(at: target.url)
                    guard snapshot.fileVersion == (try metadataPipeline.metadataFileVersion(at: target.url)) else {
                        throw TagLibManagerError.fileChanged
                    }
                    let refreshed = MetadataEditorTarget(target: target, fingerprint: currentFingerprint, snapshot: snapshot)
                    loadedTargets.append(refreshed)
                    propertyMaps[target.id] = refreshed.metadataConflictBaseline?.editorValues
                } else {
                    propertyMaps[target.id] = try metadataPipeline.rawMetadataValueMap(for: target.url)
                    loadedTargets.append(target)
                }
            } catch {
                if Task.isCancelled {
                    break
                }
                loadedTargets.append(target)
                failures.append(String(localized: "Metadata couldn’t be read from “\(target.fileName)”.\nDetails: \((error as NSError).localizedDescription)"))
            }
        }

        let errorMessage: String?
        if failures.isEmpty {
            errorMessage = nil
        } else if failures.count == 1 {
            errorMessage = failures[0]
        } else {
            errorMessage = ([ String(localized: "Metadata couldn’t be read from \(failures.count) files.") ] + failures.prefix(3) + (failures.count > 3 ? [String(localized: "Additional files that couldn’t be read: \(failures.count - 3).")] : [])).joined(separator: "\n")
        }

        return LoadedState(targets: loadedTargets, propertyMaps: propertyMaps, errorMessage: errorMessage)
    }

    nonisolated private static func normalizedFieldKey(_ key: String) -> String {
        MetadataFieldSuggestion.resolvedKey(for: key)
    }
}

struct MetadataEditorWindowView: View {
    static let windowID = "metadata-editor"

    @ObservedObject var viewModel: AudioViewModel
    @ObservedObject var store: MetadataEditorStore

    @Environment(\.dismiss) private var dismiss

    @State private var editorContext: MetadataFieldEditorContext?
    @State private var utilityContext: MetadataTextUtilitiesContext?

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 18) {
                header
                content
                VStack(alignment: .leading, spacing: 8) {
                    if let draftActionErrorMessage = store.draftActionErrorMessage {
                        Text(draftActionErrorMessage)
                            .font(.caption)
                            .foregroundStyle(.red)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    footer
                }
            }
            .padding(20)
            .frame(minWidth: 820, idealWidth: 920, maxWidth: 1040, minHeight: 540, idealHeight: 640)
            .background(Color(nsColor: .windowBackgroundColor))
            .navigationTitle(AppWindowTitle.metadataEditor)
            .toolbarBackgroundVisibility(.hidden, for: .windowToolbar)
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Color.clear
                        .frame(width: 0, height: 0)
                        .accessibilityHidden(true)
                }
            }
        }
        .background(
            MetadataEditorWindowCloseObserver(
                presentationID: store.currentPresentationID
            ) { departingPresentationID in
                store.windowWillClose(presentationID: departingPresentationID)
            }
        )
        .sheet(item: $editorContext) { context in
            MetadataFieldEntrySheet(context: context) { key, values in
                store.commitFieldEntry(context, typedKey: key, values: values)
            }
        }
        .sheet(item: $utilityContext) { context in
            MetadataTextUtilitiesSheet(store: store, rowIDs: context.rowIDs) {
                utilityContext = nil
            }
        }
        .onAppear {
            store.windowDidAppear()
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                if store.hasUnsavedChanges {
                    Text("Unsaved Changes")
                        .font(.caption.weight(.medium))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(
                            Capsule(style: .continuous)
                                .fill(Color.accentColor.opacity(0.14))
                        )
                }
            }

            Text(store.selectionSummaryText)
                .font(.headline)

            Text(store.selectionDetailText)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .textSelection(.enabled)
        }
    }

    @ViewBuilder
    private var content: some View {
        if store.isLoading {
            VStack(spacing: 10) {
                Spacer()
                ProgressView("Loading metadata…".localizedUI)
                Spacer()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if let errorMessage = store.loadErrorMessage {
            ContentUnavailableView(
                String(localized: "Metadata Couldn’t Be Read"),
                systemImage: "exclamationmark.triangle",
                description: Text(errorMessage)
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if store.rows.isEmpty {
            ContentUnavailableView(
                "No Metadata Fields",
                systemImage: "tag",
                description: Text(
                    String(localized: "The selected files have no non-empty metadata fields to show in this editor.")
                )
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            MetadataEditorTable(
                rows: store.rows,
                selectedRowIDs: $store.selectedRowIDs,
                onEditField: {
                    guard !store.isApplying else { return }
                    editorContext = store.makeEditFieldContext()
                },
                onDeleteField: { key in
                    guard !store.isApplying else { return }
                    store.deleteRows([key])
                }
            )
            .disabled(store.isApplying)
            .background(
                RoundedRectangle(cornerRadius: MetadataEditorTable.cornerRadius, style: .continuous)
                    .fill(Color(nsColor: .controlBackgroundColor))
            )
            .overlay(
                RoundedRectangle(cornerRadius: MetadataEditorTable.cornerRadius, style: .continuous)
                    .stroke(Color(nsColor: .separatorColor).opacity(0.55), lineWidth: 1)
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private var footer: some View {
        HStack(spacing: 10) {
            Button("Edit Selected…") {
                editorContext = store.makeEditFieldContext()
            }
            .disabled(store.selectedRowIDs.count != 1 || !store.isEditable || store.isApplying)

            Button("Add Field…") {
                editorContext = store.makeAddFieldContext()
            }
            .disabled(!store.isEditable || store.isApplying)

            Button("Delete Field", role: .destructive) {
                store.deleteSelectedField()
            }
            .disabled(!store.canDeleteSelectedRows || !store.isEditable || store.isApplying)

            Button("Utilities…") {
                utilityContext = MetadataTextUtilitiesContext(rowIDs: store.selectedTextRowIDs)
            }
            .disabled(store.selectedTextRowIDs.isEmpty || !store.isEditable || store.isApplying)

            Spacer()

            if store.isApplying {
                ProgressView()
                    .controlSize(.small)
            } else if store.applyBlockedByDraining {
                ProgressView()
                    .controlSize(.small)
                    .help(String(localized: "A previous save is still finishing. Wait before saving again."))
            }

            Button("Cancel") {
                store.cancelAndClose()
                dismiss()
            }
            .disabled(store.isApplying)

            Button("Done") {
                Task {
                    await commitAndDismiss()
                }
            }
            .keyboardShortcut(.defaultAction)
            .disabled(store.isLoading || !store.canStartApply)
        }
    }

    private func commitAndDismiss() async {
        if !store.hasUnsavedChanges {
            dismiss()
            return
        }

        guard let request = store.startApply() else { return }
        let applyTask = Task { @MainActor in
            let outcome = await viewModel.applyRawMetadataApplyRequest(request)
            switch store.completeApply(outcome) {
            case .dismiss:
                dismiss()
            case .remainReady, .sessionClosed:
                break
            }
        }
        store.attachApplyTask(applyTask)
        await applyTask.value
    }
}

/// Window-close ownership for the Metadata Editor.
///
/// Each observer captures the presentation identity rendered into its window;
/// when that window closes, it reports the captured departing presentation ID
/// rather than reading `store.currentPresentationID` live, so a delayed close
/// notification cannot clear a newer session.
private struct MetadataEditorWindowCloseObserver: NSViewRepresentable {
    let presentationID: MetadataEditorPresentationID?
    let onWindowWillClose: (MetadataEditorPresentationID?) -> Void

    func makeNSView(context: Context) -> MetadataEditorWindowCloseObserverView {
        let view = MetadataEditorWindowCloseObserverView()
        view.capturedPresentationID = presentationID
        view.onWindowWillClose = onWindowWillClose
        return view
    }

    func updateNSView(_ nsView: MetadataEditorWindowCloseObserverView, context: Context) {
        if let presentationID {
            nsView.capturedPresentationID = presentationID
        }
        nsView.onWindowWillClose = onWindowWillClose
    }
}

private final class MetadataEditorWindowCloseObserverView: NSView {
    var capturedPresentationID: MetadataEditorPresentationID?
    var onWindowWillClose: ((MetadataEditorPresentationID?) -> Void)?

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        detach()
        guard let window else { return }
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleWindowWillClose),
            name: NSWindow.willCloseNotification,
            object: window
        )
    }

    @objc private func handleWindowWillClose(_ notification: Notification) {
        let departingID = capturedPresentationID
        onWindowWillClose?(departingID)
    }

    private func detach() {
        NotificationCenter.default.removeObserver(
            self,
            name: NSWindow.willCloseNotification,
            object: nil
        )
    }
}
