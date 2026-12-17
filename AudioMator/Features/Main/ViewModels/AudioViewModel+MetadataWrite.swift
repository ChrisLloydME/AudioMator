import Foundation
import TagLibAudioMetadata

nonisolated func unsupportedMetadataWriteFields(
    in editPayload: MetadataEditPayload,
    forFileExtension fileExtension: String
) -> Set<MetadataFieldKey> {
    unsupportedMetadataWriteFields(
        editPayload.requestedFields,
        forFileExtension: fileExtension
    )
}

nonisolated func unsupportedMetadataWriteFields(
    _ requestedFields: Set<MetadataFieldKey>,
    forFileExtension fileExtension: String
) -> Set<MetadataFieldKey> {
    guard !requestedFields.isEmpty else { return [] }
    guard let writableFields = AudioFormatSupport.writableMetadataFields(for: fileExtension) else {
        // Missing concrete-format capability information is not permission to
        // write: treat every requested field as unsupported (fail closed).
        return requestedFields
    }
    return requestedFields.subtracting(writableFields)
}

/// One captured Inspector save target. The reviewed target and frozen payload are
/// built from `inspectorEditSourceFilesByID` at save start, before the bounded
/// batch or any suspension; the model loaded at Apply is never consulted for
/// revision authority.
private struct InspectorWritePlan: Sendable {
    enum Route: Sendable {
        case draft(ReviewedMetadataDraft, Task<MetadataAudioContentIdentity?, Never>?)
        case strict(ReviewedMetadataWrite)
        case rejected(String)
    }

    let targetID: AudioFile.ID
    let fileName: String
    let url: URL
    /// Snapshot identity of the captured Inspector source observation. Completion
    /// may advance this file's baseline only while the draft still represents it.
    let sourceSnapshotID: UUID?
    let route: Route
}

extension AudioViewModel {
    // MARK: - Inspector Writes (TagLib)

    func saveInspectorEdits() {
        guard metadataSaveProgress == nil else { return }
        guard !hasInspectorPendingReview else {
            presentMetadataWriteHUD(
                style: .warning,
                title: String(localized: "Inspector Draft Needs Review"),
                subtitle: String(localized: "Resume editing the captured files or discard the pending Inspector edits before saving.")
            )
            return
        }
        guard hasUnsavedInspectorChanges else { return }

        if selectedAudioIDs.count > 1 {
            saveMultiFileEdits()
        } else {
            saveSingleEdits()
        }
    }

    /// Writes the current inspector edits back to the selected audio file.
    ///
    /// The write is authoritatively bound to the captured Inspector source
    /// observation (`inspectorEditSourceFilesByID`): a missing source or missing
    /// disk tokens fail closed instead of borrowing the model loaded at Apply.
    /// The documented conflict-aware draft route runs through
    /// `executeReviewedDraftMetadataWrite`, whose resolver keeps its baseline,
    /// policy and audio-identity checks.
    func saveSingleEdits() {
        guard
            let edit = edit,
            let id = selectedAudioIDs.first
        else {
            return
        }

        guard editSourceFileID == id else {
            if !hasUnsavedInspectorChanges {
                refreshInspectorDraftAfterAcceptedPublication()
            } else {
                presentMetadataWriteFailure(
                    for: fileNameForInspectorTarget(id) ?? String(localized: "This file"),
                    reason: Self.inspectorSourceUnavailableMessage
                )
            }
            return
        }

        guard let sourceFile = inspectorEditSourceFilesByID[id] else {
            presentMetadataWriteFailure(
                for: fileNameForInspectorTarget(id)
                    ?? String(localized: "This file"),
                reason: Self.inspectorSourceUnavailableMessage
            )
            return
        }

        guard let receipt = captureInspectorSaveReceipt() else { return }
        let plan = makeInspectorWritePlan(
            edit: edit,
            sourceFile: sourceFile,
            sessionID: receipt.identity.sessionID,
            targetIDs: receipt.targetIDs
        )
        if case .rejected(let message) = plan.route {
            finishInspectorSave()
            presentMetadataWriteFailure(for: plan.fileName, reason: message)
            return
        }

        guard let progressToken = tryBeginMetadataSaveProgress(
            title: "Saving Metadata",
            subtitle: plan.fileName,
            totalUnitCount: 1
        ) else {
            finishInspectorSave()
            return
        }

        Task(priority: .userInitiated) {
            let result = await self.executeInspectorWritePlan(plan, publication: .immediate)
            self.updateMetadataSaveProgress(
                token: progressToken,
                subtitle: plan.fileName,
                completedUnitCount: 1
            )
            self.endMetadataSaveProgress(token: progressToken)

            switch result {
            case .success(let success):
                self.recordInspectorSaveTargetCompletion(
                    InspectorSavedTargetOutcome(
                        targetID: plan.targetID,
                        didRefreshFileModel: success.didRefreshFileModel,
                        readback: success.didRefreshFileModel
                            ? self.loadedFile(withID: plan.targetID) : nil
                    )
                )
                self.finishInspectorSave()
                self.publishInspectorSingleSaveSuccess(plan: plan, success: success)
            case .failure(let reason):
                self.finishInspectorSave()
                self.presentMetadataWriteFailure(for: plan.fileName, reason: reason)
            case .cancelled:
                self.finishInspectorSave()
                self.presentMetadataWriteCancellation(for: plan.fileName)
            }
        }
    }

    /// Applies only the modified multi-file fields to each selected file.
    ///
    /// Every target/payload pair is captured before the bounded batch starts. A
    /// selected file without a captured Inspector source observation becomes a
    /// rejected row; the live model is not used to synthesize authority.
    func saveMultiFileEdits() {
        guard selectedAudioIDs.count > 1, let multiEdit else {
            return
        }

        guard multiEdit.hasUnsavedChanges else {
            return
        }

        let completedEdits = completedInspectorEditsByID
        let editSnapshot = multiEdit
        guard let receipt = captureInspectorSaveReceipt() else { return }
        var didStartSaveTask = false
        defer {
            if !didStartSaveTask {
                finishInspectorSave()
            }
        }
        let sessionID = receipt.identity.sessionID
        let sessionTargetIDs = receipt.targetIDs

        var plans: [InspectorWritePlan] = []
        for file in files where selectedAudioIDs.contains(file.id) {
            guard let sourceFile = inspectorEditSourceFilesByID[file.id] else {
                plans.append(
                    InspectorWritePlan(
                        targetID: file.id,
                        fileName: file.url.lastPathComponent,
                        url: file.url,
                        sourceSnapshotID: nil,
                        route: .rejected(Self.inspectorSourceUnavailableMessage)
                    )
                )
                continue
            }

            guard multiEdit.hasPendingChanges(
                comparedTo: sourceFile,
                excluding: completedEdits[file.id]
            ) else {
                continue
            }

            let effectiveEdit = editSnapshot.applyingChanges(
                to: sourceFile,
                excluding: completedEdits[file.id]
            )
            plans.append(
                makeInspectorWritePlan(
                    edit: effectiveEdit,
                    sourceFile: sourceFile,
                    sessionID: sessionID,
                    targetIDs: sessionTargetIDs
                )
            )
        }
        guard !plans.isEmpty else { return }
        guard let progressToken = tryBeginMetadataSaveProgress(
            title: "Saving Metadata",
            subtitle: "Preparing \(plans.count) files…",
            totalUnitCount: plans.count
        ) else { return }
        var strictWrites: [ReviewedMetadataWrite] = []
        var conflictAwareWrites: [ReviewedMetadataWrite] = []
        for plan in plans {
            switch plan.route {
            case .draft(let draft, _): conflictAwareWrites.append(draft.write)
            case .strict(let write): strictWrites.append(write)
            case .rejected: break
            }
        }
        guard prepareMetadataMutationDirectoryAccess(for: strictWrites, conflictAwareWrites: conflictAwareWrites) else {
            endMetadataSaveProgress(token: progressToken)
            return
        }
        didStartSaveTask = true

        Task(priority: .userInitiated) {
            self.isInspectorBatchSaveActive = true
            defer { self.isInspectorBatchSaveActive = false }
            var summary = BatchMetadataOperationSummary(totalTargets: plans.count)
            var completedCount = 0
            var resultsByIndex: [Int: MetadataWriteExecutionResult] = [:]

            await MetadataBatchExecutor.execute(count: plans.count) { index in
                let plan = plans[index]
                return await self.executeInspectorWritePlan(plan, publication: .batched)
            } onCompletion: { (index: Int, result: MetadataWriteExecutionResult) in
                let plan = plans[index]
                completedCount += 1
                resultsByIndex[index] = result
                self.updateMetadataSaveProgress(
                    token: progressToken,
                    subtitle: plan.fileName,
                    completedUnitCount: completedCount
                )

                if case .success(let success) = result {
                    self.recordInspectorSaveTargetCompletion(
                        InspectorSavedTargetOutcome(
                            targetID: plan.targetID,
                            didRefreshFileModel: success.didRefreshFileModel,
                            readback: success.didRefreshFileModel
                                ? self.loadedFile(withID: plan.targetID) : nil
                        )
                    )
                }
            }

            // Keep issue presentation in captured plan order, independent of disk timing.
            for (index, plan) in plans.enumerated() {
                guard let result = resultsByIndex[index] else { continue }
                switch result {
                case .success(let success):
                    summary.succeeded += 1
                    summary.allSuccessfulFilesRefreshed =
                        summary.allSuccessfulFilesRefreshed && success.didRefreshFileModel

                    if !success.warnings.isEmpty {
                        summary.warningIssues.append(
                            BatchMetadataWriteIssue(
                                fileName: plan.fileName,
                                messages: success.warnings
                            )
                        )
                    }
                case .failure(let reason):
                    summary.failureIssues.append(
                        BatchMetadataWriteIssue(
                            fileName: plan.fileName,
                            messages: [reason]
                        )
                    )
                case .cancelled:
                    summary.recordCancelledFiles([plan.fileName])
                }
            }

            self.updateMetadataSaveProgress(
                token: progressToken,
                subtitle: "Finishing…",
                completedUnitCount: plans.count
            )
            self.endMetadataSaveProgress(token: progressToken)

            let didCompleteAllMultiTargets = summary.failureIssues.isEmpty
                && summary.cancelledCount == 0
                && summary.succeeded > 0
                && summary.allSuccessfulFilesRefreshed
            self.finishInspectorSave(didCompleteAllMultiTargets: didCompleteAllMultiTargets)
            self.presentBatchMetadataOperationSummary(summary)
        }
    }

    // MARK: - Inspector captured plan construction and execution

    /// Builds the frozen reviewed plan for one captured Inspector target.
    private func makeInspectorWritePlan(
        edit: SingleFileEditModel,
        sourceFile: AudioFile,
        sessionID: InspectorDraftSessionID,
        targetIDs: [AudioFile.ID]
    ) -> InspectorWritePlan {
        // Capture the F3 draft identity with the plan so a completion can be
        // scoped to the draft that submitted it. Session IDs never substitute for
        // disk tokens; they only guard presentation.
        _ = InspectorDraftIdentity(
            sessionID: sessionID,
            targetIDs: targetIDs,
            editGeneration: 0,
            artworkGeneration: 0
        )

        let targetID = sourceFile.id
        let fileName = sourceFile.url.lastPathComponent
        let url = sourceFile.url
        let snapshotID: UUID? = sourceFile.snapshotID

        func plan(_ route: InspectorWritePlan.Route) -> InspectorWritePlan {
            InspectorWritePlan(
                targetID: targetID,
                fileName: fileName,
                url: url,
                sourceSnapshotID: snapshotID,
                route: route
            )
        }

        guard !sourceFile.requiresMetadataRefreshBeforeWriting else {
            return plan(.rejected(Self.inspectorRecoveryRequiredMessage))
        }
        guard isTagWriteSupportedExtension(sourceFile.url.pathExtension) else {
            return plan(.rejected(String(localized: "AudioMator doesn't support saving metadata to this file format.")))
        }
        guard let write = ReviewedMetadataWriteFactory.semanticWrite(
            edit: edit,
            comparedTo: sourceFile,
            projector: metadataPipeline
        ) else {
            return plan(.rejected(Self.inspectorSourceUnavailableMessage))
        }

        switch write.projection.validation {
        case .rejected(let message):
            return plan(.rejected(message))
        case .unsupported(let fields):
            return plan(.rejected(Self.unsupportedInspectorFieldsMessage(fields)))
        case .executable:
            break
        }

        // If the draft is dirty but projects to no writable metadata operations
        // (for example a padding-only number text edit), reject instead of
        // reporting a false save success.
        if write.isNoOp {
            if edit.hasUnsavedChanges(comparedTo: sourceFile) {
                return plan(.rejected(Self.inspectorNoOpWriteMessage))
            }
            return plan(.strict(write))
        }

        let policy = MetadataConflictPolicy.load(from: conflictPolicyDefaults)
        if let baseline = sourceFile.metadataConflictBaseline {
            return plan(.draft(ReviewedMetadataDraft(
                write: write,
                baseline: baseline,
                policy: policy
            ), inspectorAudioContent[sourceFile.snapshotID]))
        }
        return plan(.strict(write))
    }

    private func executeInspectorWritePlan(
        _ plan: InspectorWritePlan,
        publication: MetadataPublicationPolicy
    ) async -> MetadataWriteExecutionResult {
        switch plan.route {
        case .rejected(let message):
            return .failure(message)
        case .strict(let write):
            return await executeReviewedMetadataWrite(write, publication: publication)
        case .draft(let draft, let capture):
            guard let capture, draft.policy != .requireReload else {
                return await executeReviewedDraftMetadataWrite(draft, publication: publication)
            }

            let target = draft.write.target
            let revisionDrifted = await Task.detached { [metadataPipeline] in
                guard let version = try? metadataPipeline.metadataFileVersion(at: target.url) else {
                    return false
                }
                return version != target.version
            }.value
            // This read only decides whether to await the original observation's
            // capture. The resolver independently validates the revision and
            // identity in the reservation, including drift after this check.
            guard revisionDrifted, let identity = await capture.value else {
                return await executeReviewedDraftMetadataWrite(draft, publication: publication)
            }
            let bound = ReviewedMetadataDraft(
                write: draft.write, baseline: draft.baseline.bindingAudioContent(identity), policy: draft.policy
            )
            return await executeReviewedDraftMetadataWrite(bound, publication: publication)
        }
    }

    /// Presents the single-file save outcome. Draft baseline advancement is done
    /// by the F3 draft-session completion before this presentation helper.
    private func publishInspectorSingleSaveSuccess(
        plan: InspectorWritePlan,
        success: MetadataWriteSuccessOutcome
    ) {
        if success.warnings.isEmpty {
            presentMetadataWriteSuccess(for: plan.fileName)
        } else {
            presentMetadataWriteWarning(
                title: String(localized: "Changes Saved with Warnings"),
                fileName: plan.fileName,
                warnings: success.warnings
            )
        }
    }

    private func fileNameForInspectorTarget(_ id: AudioFile.ID) -> String? {
        inspectorEditSourceFilesByID[id]?.url.lastPathComponent
            ?? files.first(where: { $0.id == id })?.url.lastPathComponent
    }

    private static func unsupportedInspectorFieldsMessage(
        _ fields: Set<MetadataFieldKey>
    ) -> String {
        let labels = ListFormatter.localizedString(byJoining: fields.map {
            MetadataFieldRegistry.schema(for: $0)?.displayName ?? String(localized: "Metadata field")
        }.sorted())
        return String(localized: "Changes to \(labels) can’t be saved in this file format. No changes were saved.")
    }

    private static var inspectorSourceUnavailableMessage: String {
        String(localized: "The file couldn’t be checked for changes. Choose Reload from Disk from its context menu before continuing.")
    }

    private static var inspectorRecoveryRequiredMessage: String {
        String(localized: "The file couldn’t be checked after it moved. Before editing, choose Reload from Disk from the file’s context menu.")
    }

    private static var inspectorNoOpWriteMessage: String {
        String(localized: "No writable metadata changes were produced for this file.")
    }

    func presentBatchMetadataOperationSummary(_ summary: BatchMetadataOperationSummary) {
        guard summary.totalTargets > 0 else { return }

        saveIssueLogStore.record(summary: summary)

        presentMetadataWriteHUD(
            style: summary.hudStyle,
            title: summary.hudTitle,
            subtitle: summary.hudSubtitle
        )
    }

}
