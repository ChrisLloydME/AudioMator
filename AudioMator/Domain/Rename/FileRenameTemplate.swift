import Darwin
import Foundation

nonisolated extension FileRenameMetadataField {
    var displayName: String {
        switch self {
        case .title:
            return L10n.string("Title")
        case .artist:
            return L10n.string("Artist")
        case .album:
            return L10n.string("Album")
        case .albumArtist:
            return L10n.string("Album Artist")
        case .composer:
            return L10n.string("Composer")
        case .genre:
            return L10n.string("Genre")
        case .year:
            return L10n.string("Year")
        case .date:
            return L10n.string("Date")
        case .originalReleaseDate:
            return L10n.string("Original Release Date")
        case .trackNumberText:
            return L10n.string("Track Number")
        case .discNumberText:
            return L10n.string("Disc Number")
        case .comment:
            return L10n.string("Comment")
        case .releaseDate:
            return L10n.string("Release Date")
        case .publisher:
            return L10n.string("Publisher")
        case .copyright:
            return L10n.string("Copyright")
        case .credits:
            return L10n.string("Credits")
        case .ignore:
            return L10n.string("Ignore")
        }
    }
}

/// Raw values map one-to-one to `FileRenameCoreStatus`; keep them aligned.
nonisolated enum FileRenamePreviewStatus: String, Equatable, Sendable {
    case ready
    case unchanged
    case emptyName
    case nameTooLong
    case sourceUnavailable
    case duplicateTarget
    case existingFile

    var title: String {
        switch self {
        case .ready:
            return L10n.string("Ready")
        case .unchanged:
            return L10n.string("Unchanged")
        case .emptyName:
            return L10n.string("Filename Is Empty")
        case .nameTooLong:
            return L10n.string("Filename Too Long")
        case .sourceUnavailable:
            return L10n.string("Couldn't Check File")
        case .duplicateTarget:
            return L10n.string("Same New Filename")
        case .existingFile:
            return L10n.string("Name Already in Use")
        }
    }

    var message: String {
        switch self {
        case .ready:
            return L10n.string("This file can be renamed.")
        case .unchanged:
            return L10n.string("The generated filename already matches the current file.")
        case .emptyName:
            return L10n.string("This template produces an empty filename. Add text or a field with a value.")
        case .nameTooLong:
            return L10n.string("The new filename is too long for this location. Shorten the template or the values used in it.")
        case .sourceUnavailable:
            return L10n.string("The file couldn’t be checked for changes. Choose Reload from Disk from its context menu before continuing.")
        case .duplicateTarget:
            return L10n.string("These files would have the same new filename. Add a field that makes each name different.")
        case .existingFile:
            return L10n.string("Another file already uses this name in the destination folder. Choose a different name.")
        }
    }

    var isError: Bool {
        switch self {
        case .ready, .unchanged:
            return false
        case .emptyName, .nameTooLong, .sourceUnavailable, .duplicateTarget, .existingFile:
            return true
        }
    }
}

nonisolated struct FileRenamePreviewRow: Identifiable, Sendable {
    let id: AudioFile.ID
    let currentName: String
    let previewName: String
    let sourceURL: URL
    let destinationURL: URL?
    let expectedFileFingerprint: AudioFileFingerprint?
    let status: FileRenamePreviewStatus
}

nonisolated struct FileRenameOperation: Identifiable, Sendable {
    let id: UUID
    let sourceURL: URL
    let destinationURL: URL
    let expectedFileFingerprint: AudioFileFingerprint
}

nonisolated struct FileRenamePlan: Sendable {
    let template: String
    let validationMessage: String?
    let rows: [FileRenamePreviewRow]
    let operations: [FileRenameOperation]

    var totalTargets: Int {
        rows.count
    }

    var readyCount: Int {
        operations.count
    }

    var unchangedCount: Int {
        rows.filter { $0.status == .unchanged }.count
    }

    var issueCount: Int {
        rows.filter { $0.status.isError }.count + (validationMessage == nil ? 0 : 1)
    }

    var hasIssues: Bool {
        issueCount > 0
    }

    var canApply: Bool {
        validationMessage == nil && readyCount > 0
    }
}

nonisolated func makeFileRenamePlan(template: String, targetFiles: [AudioFile]) -> FileRenamePlan {
    guard template.utf8.count <= maximumFileRenameTemplateUTF8ByteCount else {
        return FileRenamePlan(
            template: template,
            validationMessage: L10n.string("This filename template is too long. Shorten it before continuing."),
            rows: [],
            operations: []
        )
    }

    let document = FileRenameTemplateDocument(rawValue: template)

    guard !document.isVisuallyEmpty, !targetFiles.isEmpty else {
        return FileRenamePlan(template: template, validationMessage: nil, rows: [], operations: [])
    }

    if let validationMessage = fileRenameTemplateSyntaxValidationMessage(document) {
        return FileRenamePlan(
            template: template,
            validationMessage: validationMessage,
            rows: [],
            operations: []
        )
    }

    let usesDate = document.segments.contains { segment in
        guard case .field(let field) = segment else { return false }
        return [FileRenameMetadataField.year, .date, .releaseDate, .originalReleaseDate].contains(field)
    }
    if usesDate, targetFiles.contains(where: { $0.hasUnverifiedIndependentDateProjection }) {
        return FileRenamePlan(template: template,
            validationMessage: String(localized: "These separate date fields couldn’t be verified in ID3v2.3 tags. Leave them out of the filename template."),
            rows: [], operations: [])
    }

    let builder = FileRenamePlanBuilder()
    return builder.makePlan(document: document, targetFiles: targetFiles)
}

nonisolated private struct FileRenameFieldValueResolver: Sendable {
    func resolve(_ field: FileRenameMetadataField, for file: AudioFile) -> String {
        switch field {
        case .title:
            return file.title
        case .artist:
            return file.artist
        case .album:
            return file.album
        case .albumArtist:
            return file.albumArtist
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
        case .trackNumberText:
            return file.trackNumberText.isEmpty
                ? formatTrackIndex(file.track, total: file.trackTotal)
                : file.trackNumberText
        case .discNumberText:
            return file.discNumberText.isEmpty
                ? formatTrackIndex(file.disc, total: file.discTotal)
                : file.discNumberText
        case .comment:
            return file.comment
        case .releaseDate:
            return file.releaseDate
        case .publisher:
            return file.publisher
        case .copyright:
            return file.copyright
        case .credits:
            return file.credits
        case .ignore:
            return ""
        }
    }
}

nonisolated private struct FileRenameRenderer: Sendable {
    let resolver = FileRenameFieldValueResolver()

    func render(document: FileRenameTemplateDocument, for file: AudioFile) -> String {
        var rendered = ""
        rendered.reserveCapacity(document.rawValue.count)

        for segment in document.segments {
            switch segment {
            case .literal(let literal):
                rendered += literal
            case .field(let field):
                rendered += resolver.resolve(field, for: file)
            }
        }

        return rendered
    }
}

nonisolated private struct FileRenameDraftRow: Sendable {
    let row: FileRenamePreviewRow
    let sourceKey: String?
    let destinationKey: String?
    let destinationExists: Bool
}

nonisolated private struct FileRenamePlanBuilder: Sendable {
    let renderer = FileRenameRenderer()
    let sanitizer = FileRenameSanitizer()

    func makePlan(document: FileRenameTemplateDocument, targetFiles: [AudioFile]) -> FileRenamePlan {
        var drafts: [FileRenameDraftRow] = []
        drafts.reserveCapacity(targetFiles.count)

        for file in targetFiles {
            // Cancellation propagates into the per-file render/collision loop.
            if Task.isCancelled {
                return FileRenamePlan(
                    template: document.rawValue,
                    validationMessage: nil,
                    rows: [],
                    operations: []
                )
            }
            let renderedBaseName = renderer.render(document: document, for: file)

            guard let sanitizedBaseName = sanitizer.sanitizeBaseName(renderedBaseName) else {
                drafts.append(
                    FileRenameDraftRow(
                        row: FileRenamePreviewRow(
                            id: file.id,
                            currentName: file.url.lastPathComponent,
                            previewName: "Empty filename",
                            sourceURL: file.url,
                            destinationURL: nil,
                            expectedFileFingerprint: nil,
                            status: .emptyName
                        ),
                        sourceKey: nil,
                        destinationKey: nil,
                        destinationExists: false
                    )
                )
                continue
            }

            let destinationURL = makeRenamedFileURL(from: file.url, baseName: sanitizedBaseName)
            let sourceParentPath = file.url.deletingLastPathComponent().standardizedFileURL.resolvingSymlinksInPath().path
            let destinationParentPath = destinationURL.deletingLastPathComponent().standardizedFileURL.resolvingSymlinksInPath().path
            let isExactSameEntry = sourceParentPath == destinationParentPath
                && file.url.lastPathComponent == destinationURL.lastPathComponent
            let sourceKey = fileRenameCollisionKey(for: file.url)
            let destinationKey = fileRenameCollisionKey(for: destinationURL)
            let destinationExists = Self.directoryEntryExists(at: destinationURL)
            // A coherent observation is the only source of move authority. The
            // planner never revives a blocked or display-only source with a stat probe.
            let expectedFileFingerprint = file.fileFingerprint

            let status: FileRenamePreviewStatus
            if isExactSameEntry {
                status = .unchanged
            } else if destinationURL.lastPathComponent.utf8.count > 255 {
                status = .nameTooLong
            } else if expectedFileFingerprint == nil {
                status = .sourceUnavailable
            } else {
                status = .ready
            }
            drafts.append(
                FileRenameDraftRow(
                    row: FileRenamePreviewRow(
                        id: file.id,
                        currentName: file.url.lastPathComponent,
                        previewName: destinationURL.lastPathComponent,
                        sourceURL: file.url,
                        destinationURL: destinationURL,
                        expectedFileFingerprint: expectedFileFingerprint,
                        status: status
                    ),
                    sourceKey: sourceKey,
                    destinationKey: destinationKey,
                    destinationExists: destinationExists
                )
            )
        }

        let coreDrafts = drafts.map { draft in
            FileRenameCoreDraft(
                id: draft.row.id,
                sourceKey: draft.sourceKey,
                destinationKey: draft.destinationKey,
                destinationExists: draft.destinationExists,
                initialStatus: FileRenameCoreStatus(status: draft.row.status)
            )
        }
        let finalizedStatuses = FileRenameCollisionPolicy.finalizedStatuses(for: coreDrafts)
        let rows = finalizeRows(from: drafts, finalizedStatuses: finalizedStatuses)
        let operations = rows.compactMap { row -> FileRenameOperation? in
            guard
                row.status == .ready,
                let destinationURL = row.destinationURL,
                let expectedFileFingerprint = row.expectedFileFingerprint
            else {
                return nil
            }

            return FileRenameOperation(
                id: row.id,
                sourceURL: row.sourceURL,
                destinationURL: destinationURL,
                expectedFileFingerprint: expectedFileFingerprint
            )
        }

        if operations.count > RenameJournalFormat.maximumEntryCount {
            return FileRenamePlan(
                template: document.rawValue,
                validationMessage: String(
                    localized: "AudioMator can rename up to \(RenameJournalFormat.maximumEntryCount) files in one batch (this selection has \(operations.count) ready to rename). Split the batch into smaller groups."
                ),
                rows: rows,
                operations: []
            )
        }

        return FileRenamePlan(
            template: document.rawValue,
            validationMessage: nil,
            rows: rows,
            operations: operations
        )
    }

    private static func directoryEntryExists(at url: URL) -> Bool {
        var statBuffer = stat()
        return url.withUnsafeFileSystemRepresentation { path in
            guard let path else { return false }
            return lstat(path, &statBuffer) == 0
        }
    }

    private func finalizeRows(
        from drafts: [FileRenameDraftRow],
        finalizedStatuses: [AudioFile.ID: FileRenameCoreStatus]
    ) -> [FileRenamePreviewRow] {
        drafts.map { draft in
            guard
                let coreStatus = finalizedStatuses[draft.row.id],
                let status = FileRenamePreviewStatus(coreStatus: coreStatus),
                status != draft.row.status
            else {
                return draft.row
            }

            return FileRenamePreviewRow(
                id: draft.row.id,
                currentName: draft.row.currentName,
                previewName: draft.row.previewName,
                sourceURL: draft.row.sourceURL,
                destinationURL: draft.row.destinationURL,
                expectedFileFingerprint: draft.row.expectedFileFingerprint,
                status: status
            )
        }
    }
}

nonisolated private extension FileRenameCoreStatus {
    init(status: FileRenamePreviewStatus) {
        // Both status types keep their raw values in lockstep. If a future case
        // ever lacked a core counterpart, fail closed to an issue status so no
        // rename is planned for it rather than guessing a ready/unchanged state.
        self = Self(rawValue: status.rawValue) ?? .sourceUnavailable
    }
}

nonisolated private extension FileRenamePreviewStatus {
    init?(coreStatus: FileRenameCoreStatus) {
        self.init(rawValue: coreStatus.rawValue)
    }
}

nonisolated let maximumFileRenameTemplateUTF8ByteCount = 16_384

nonisolated func fileRenameTemplateSyntaxValidationMessage(_ document: FileRenameTemplateDocument) -> String? {
    if document.hasUnterminatedPlaceholder {
        return L10n.string("A field is missing its closing }}. Complete it, for example {{title}}.")
    }

    if let unknownPlaceholderName = document.unknownPlaceholderNames.first {
        let name = unknownPlaceholderName.isEmpty ? "{{}}" : "{{\(unknownPlaceholderName)}}"
        return String(localized: "“\(name)” isn't a supported field. Choose a field from the available list.")
    }

    if document.segments.count > 256 {
        return L10n.string("This filename template has too many parts. Remove some fields or separators.")
    }

    return nil
}

nonisolated private func makeRenamedFileURL(from sourceURL: URL, baseName: String) -> URL {
    let directoryURL = sourceURL.deletingLastPathComponent()
    let extensionText = sourceURL.pathExtension

    if extensionText.isEmpty {
        return directoryURL.appendingPathComponent(baseName, isDirectory: false)
    }

    return directoryURL
        .appendingPathComponent(baseName, isDirectory: false)
        .appendingPathExtension(extensionText)
}

nonisolated private func fileRenameCollisionKey(for url: URL) -> String {
    FileSystemPathSemantics.directoryEntryKey(for: url)
}
