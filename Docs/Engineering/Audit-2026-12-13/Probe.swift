import Darwin
import Foundation
import TagLibAudioMetadata
@testable import AudioMator

@main
struct AuditProbe {
    static func main() async throws {
        switch CommandLine.arguments.dropFirst().first {
        case "csv":
            probeCSV()
        case "csv-position-scale":
            probeCSVPositionScale()
        case "snapshot-scale":
            for path in CommandLine.arguments.dropFirst(2) {
                try await probeSnapshotScale(at: URL(fileURLWithPath: path))
            }
        case "text-encoding":
            probeTextEncoding()
        case "rename":
            probeRename()
        case "leases":
            probeScopeLeases()
        case "raw-key":
            for path in CommandLine.arguments.dropFirst(2) {
                try await probeRawKey(at: URL(fileURLWithPath: path))
            }
        case "cut-field":
            for path in CommandLine.arguments.dropFirst(2) {
                try await probeCutField(at: URL(fileURLWithPath: path))
            }
        case "text-token":
            for path in CommandLine.arguments.dropFirst(2) {
                try await probeRemovalSpelling(at: URL(fileURLWithPath: path))
            }
        case "replacement-import":
            guard let path = CommandLine.arguments.dropFirst(2).first else {
                preconditionFailure("Provide a disposable FLAC fixture.")
            }
            try await probeReplacementImport(at: URL(fileURLWithPath: path))
        case "musicbrainz":
            for path in CommandLine.arguments.dropFirst(2) {
                try await probeMusicBrainz(at: URL(fileURLWithPath: path))
            }
        case "load-library":
            guard let path = CommandLine.arguments.dropFirst(2).first else {
                preconditionFailure("Provide a disposable directory of FLAC fixtures.")
            }
            let cap = CommandLine.arguments.dropFirst(3).first.flatMap(Int.init) ?? 160
            try await probeLibraryLoad(at: URL(fileURLWithPath: path, isDirectory: true), cap: cap)
        case "monitor-order":
            guard let path = CommandLine.arguments.dropFirst(2).first else {
                preconditionFailure("Provide an empty disposable watch root.")
            }
            try await probeMonitorOrder(at: URL(fileURLWithPath: path, isDirectory: true))
        case "itunes-link":
            try await probeiTunesLink()
        case "itunes-incomplete-album":
            for path in CommandLine.arguments.dropFirst(2) {
                try await probeiTunesIncompleteAlbum(at: URL(fileURLWithPath: path))
            }
        case "finder-artwork-size":
            let paths = Array(CommandLine.arguments.dropFirst(2))
            precondition(paths.count == 2, "Provide disposable audio and artwork files.")
            try await probeFinderArtworkSize(audio: URL(fileURLWithPath: paths[0]), artwork: URL(fileURLWithPath: paths[1]))
        case "provider-spelling":
            guard let path = CommandLine.arguments.dropFirst(2).first else {
                preconditionFailure("Provide a disposable FLAC fixture.")
            }
            try await probeProviderSpelling(at: URL(fileURLWithPath: path))
        case "musicbrainz-query":
            try await probeMusicBrainzQuery()
        case "musicbrainz-cancel":
            try await probeMusicBrainzCancellation()
        case "clear-diagnostic-log":
            guard let path = CommandLine.arguments.dropFirst(2).first else {
                preconditionFailure("Provide a new disposable directory path.")
            }
            try probeClearDiagnosticLog(in: URL(fileURLWithPath: path, isDirectory: true))
        case "mp4-grouping":
            for path in CommandLine.arguments.dropFirst(2) {
                try await probeMP4Grouping(at: URL(fileURLWithPath: path))
            }
        case "mp4-title":
            for path in CommandLine.arguments.dropFirst(2) {
                try await probeMP4Title(at: URL(fileURLWithPath: path))
            }
        case "mapping-registry":
            for field in MetadataFieldRegistry.allSchemas {
                let targets = field.nativeTargets.map {
                    [$0.family.rawValue, $0.storage.rawValue, $0.nativeIdentity, String($0.preferredWrite)]
                }
                let record: [String: Any] = [
                    "field": field.key.rawValue,
                    "semantic": field.semanticKey,
                    "keys": field.propertyMapKeys,
                    "targets": targets,
                ]
                let json = try JSONSerialization.data(withJSONObject: record, options: .sortedKeys)
                print(String(decoding: json, as: UTF8.self))
            }
        case "wav-track":
            for path in CommandLine.arguments.dropFirst(2) {
                try await probeWAVTrack(at: URL(fileURLWithPath: path))
            }
        case "slow-head":
            guard let path = CommandLine.arguments.dropFirst(2).first else {
                preconditionFailure("Provide a disposable directory of FLAC fixtures.")
            }
            try await probeSlowHead(at: URL(fileURLWithPath: path, isDirectory: true))
        case "watched":
            guard let path = CommandLine.arguments.dropFirst(2).first else {
                preconditionFailure("Provide a disposable watched directory with a blocked child.")
            }
            try await probeWatchedFolder(at: URL(fileURLWithPath: path, isDirectory: true))
        case "rename-stale":
            guard let path = CommandLine.arguments.dropFirst(2).first else {
                preconditionFailure("Provide a disposable directory with source.flac and retired.flac.")
            }
            try await probeRenameStaleMembership(at: URL(fileURLWithPath: path, isDirectory: true))
        case "lrclib":
            probeLyricsMatch()
        case "lrclib-write":
            for path in CommandLine.arguments.dropFirst(2) {
                try await probeLyricsWrite(at: URL(fileURLWithPath: path))
            }
        case "rename-symlink":
            guard let path = CommandLine.arguments.dropFirst(2).first else {
                preconditionFailure("Provide a disposable source file.")
            }
            try await probeRenameSymlink(at: URL(fileURLWithPath: path))
        case "number-text":
            guard let path = CommandLine.arguments.dropFirst(2).first else {
                preconditionFailure("Provide a disposable MP3 fixture.")
            }
            try await probeNumberText(at: URL(fileURLWithPath: path))
        case "metadata":
            for path in CommandLine.arguments.dropFirst(2) {
                try await probeMetadata(at: URL(fileURLWithPath: path))
            }
        default:
            preconditionFailure("Provide csv, rename, rename-symlink, watched, number-text, or metadata.")
        }
    }

    static func probeCSV() {
        let cases = [
            ["Ordinary title", "Second"],
            ["First", "\u{0301}Accent at start"],
            ["First", ",\u{FE0F}Variation selector after comma"],
            ["First", "\u{0301}Needs, quoting"]
        ]
        for row in cases {
            let encoded = MetadataExchangeCSV.serialize([row])
            do {
                let decoded = try MetadataExchangeCSV.parse(encoded)
                print("CSV", decoded == [row] ? "round-trip" : "mismatch",
                      String(reflecting: encoded), String(reflecting: decoded))
            } catch {
                print("CSV rejected", String(reflecting: encoded), error.localizedDescription)
            }
        }
    }

    static func probeTextEncoding() {
        for title in ["Ordinary title", "Live recording \u{FFFD} bonus track"] {
            let csv = MetadataExchangeProfile.markerLine() + "\r\n" + MetadataExchangeCSV.serialize([[title]])
            for prefix: [UInt8] in [[], [0xEF, 0xBB, 0xBF]] {
                let bytes = Data(prefix) + Data(csv.utf8)
                do {
                    let decoded = try MetadataExchangeExternalTextFileLoader.decode(bytes)
                    print("encoding", "BOM", !prefix.isEmpty, "expected", title.debugDescription,
                          "decoded", decoded.debugDescription, "unchanged", decoded == csv)
                } catch {
                    print("encoding", "BOM", !prefix.isEmpty, "expected", title.debugDescription,
                          "rejected", error.localizedDescription)
                }
            }
        }
    }

    static func probeRename() {
        let clock = ContinuousClock()
        for count in [250, 500, 1_000, 2_000, 4_000] {
            let rows = (0..<count).map { index in
                FileRenameCoreDraft(id: index, sourceKey: "\(index).flac",
                                    destinationKey: "\(index + 1).flac",
                                    destinationExists: true, initialStatus: .ready)
            }
            let before = clock.now
            let statuses = FileRenameCollisionPolicy.finalizedStatuses(for: rows)
            print("rename", count, before.duration(to: clock.now),
                  statuses.values.filter { $0 == .existingFile }.count)
        }
    }

    @MainActor
    static func probeScopeLeases() {
        let clock = ContinuousClock()
        let url = URL(fileURLWithPath: "/nonexistent-audit-lease")
        for count in [250, 500, 1_000, 2_000, 4_000, 8_000] {
            let leases = QuickImportScopeLeases(access: AuditNoScope())
            let owner = QuickImportScopeOwner.job(UUID())
            let keys = (0..<count).map(String.init)
            let start = clock.now
            for key in keys {
                leases.acquire(url: url, key: key, owner: owner)
            }
            let acquired = clock.now
            for key in keys {
                leases.release(key: key, owner: owner)
            }
            print("leases", count, "acquire", start.duration(to: acquired),
                  "release", acquired.duration(to: clock.now), "OS starts suppressed by probe", count)
        }
    }

    @MainActor
    static func probeRawKey(at url: URL) async throws {
        let directory = url.deletingLastPathComponent()
        let defaults = InMemoryAuditDefaults()
        let pipeline = TagLibAudioMetadataPipeline()
        let version = try pipeline.metadataFileVersion(at: url)
        _ = try pipeline.writeRawMetadataPatch(
            RawMetadataPatch(valuesToSet: ["CUSTOMNOTE": ["old-value"]]),
            to: url, expectedVersion: version
        )
        let app = AudioViewModel(
            watchedFolderStore: WatchedFolderStore(userDefaults: defaults),
            fileAccessGrantStore: FileAccessGrantStore(userDefaults: defaults),
            metadataPipeline: pipeline,
            saveIssueLogStore: SaveIssueLogStore(fileURL: directory.appendingPathComponent(".audit-issues.json")),
            conflictPolicyDefaults: defaults,
            renameJournalStore: LocalRenameJournalStore(directoryURL: directory.appendingPathComponent(".audit-journal")),
            renameJournalAutoClassification: false
        )
        app.mutationDirectoryAccessRequester = { _ in nil }
        app.importQuickFiles(from: [url])
        for _ in 0..<100 where app.activeQuickImportTaskCount != 0 {
            try await Task.sleep(for: .milliseconds(40))
        }
        precondition(app.files.count == 1)
        let file = app.files[0]
        let editor = MetadataEditorStore(metadataPipeline: pipeline)
        editor.present(targetFiles: [file])
        for _ in 0..<100 where editor.isLoading {
            try await Task.sleep(for: .milliseconds(40))
        }
        precondition(editor.isEditable)
        let key = url.lastPathComponent.hasPrefix("uppercase") ? "CUSTOMNOTE" : "customnote"
        let staging = editor.addField(key: key, values: ["user-edit"])
        let request = editor.startApply()!
        let draft = request.submittedPropertyMaps[file.id] ?? [:]
        print("raw-key", url.lastPathComponent, staging, "draft existing", draft["CUSTOMNOTE"] as Any,
              "draft variant", draft["customnote"] as Any)

        if url.lastPathComponent.contains("external") {
            let before = try Data(contentsOf: url)
            let range = before.range(of: Data("old-value".utf8))!
            precondition(before.suffix(from: range.upperBound).range(of: Data("old-value".utf8)) == nil)
            let handle = try FileHandle(forWritingTo: url)
            try handle.seek(toOffset: UInt64(range.lowerBound))
            try handle.write(contentsOf: Data("disk-edit".utf8))
            try handle.close()
            let disk = try pipeline.rawMetadataValueMap(for: url)["CUSTOMNOTE"]
            precondition(disk == ["disk-edit"])
        }

        let outcome = await app.applyRawMetadataApplyRequest(request)
        print("raw-key", url.lastPathComponent, "success", outcome.didApplyAllChanges,
              "stored", try pipeline.rawMetadataValueMap(for: url)["CUSTOMNOTE"] as Any,
              "status", app.metadataWriteHUD?.subtitle as Any)
    }

    @MainActor
    static func probeCutField(at url: URL) async throws {
        let directory = url.deletingLastPathComponent()
        let defaults = InMemoryAuditDefaults()
        let pipeline = TagLibAudioMetadataPipeline()
        let version = try pipeline.metadataFileVersion(at: url)
        _ = try pipeline.writeRawMetadataPatch(
            RawMetadataPatch(valuesToSet: ["ARTIST": ["First Artist", "Second Artist"]]),
            to: url, expectedVersion: version
        )
        let app = AudioViewModel(
            watchedFolderStore: WatchedFolderStore(userDefaults: defaults),
            fileAccessGrantStore: FileAccessGrantStore(userDefaults: defaults),
            metadataPipeline: pipeline,
            saveIssueLogStore: SaveIssueLogStore(fileURL: directory.appendingPathComponent(".audit-issues.json")),
            conflictPolicyDefaults: defaults,
            renameJournalStore: LocalRenameJournalStore(directoryURL: directory.appendingPathComponent(".audit-journal")),
            renameJournalAutoClassification: false
        )
        app.mutationDirectoryAccessRequester = { _ in nil }
        app.importQuickFiles(from: [url])
        for _ in 0..<100 where app.activeQuickImportTaskCount != 0 {
            try await Task.sleep(for: .milliseconds(40))
        }
        precondition(app.files.count == 1)
        let before = try pipeline.rawMetadataValueMap(for: url)
        let plan = MetadataFieldTransferPlanner.makePlan(
            source: .artist, destination: .albumArtist, operation: .cut,
            targetFiles: app.files, projector: pipeline
        )
        print("cut before", url.pathExtension, before["ARTIST"] as Any, "app Artist", app.files[0].artist,
              "preview", plan.rows.flatMap(\.changes).map { ($0.field.placeholderName, $0.currentValue, $0.importedValue, $0.willWrite) })
        let result = await app.applyMetadataExchangeWriteEntries(plan.writeEntries)
        let after = try pipeline.rawMetadataValueMap(for: url)
        print("cut after", url.pathExtension, "successful", result?.succeeded as Any,
              "artist", after["ARTIST"] as Any, "album artist", after["ALBUMARTIST"] as Any)
    }

    @MainActor
    static func probeRemovalSpelling(at url: URL) async throws {
        let directory = url.deletingLastPathComponent()
        let defaults = InMemoryAuditDefaults()
        let pipeline = TagLibAudioMetadataPipeline()
        let value = url.lastPathComponent.hasPrefix("control") ? "<remove>" : " <remove> "
        let version = try pipeline.metadataFileVersion(at: url)
        _ = try pipeline.writeRawMetadataPatch(
            RawMetadataPatch(valuesToSet: ["TITLE": [value]]), to: url, expectedVersion: version
        )
        let app = AudioViewModel(
            watchedFolderStore: WatchedFolderStore(userDefaults: defaults),
            fileAccessGrantStore: FileAccessGrantStore(userDefaults: defaults),
            metadataPipeline: pipeline,
            saveIssueLogStore: SaveIssueLogStore(fileURL: directory.appendingPathComponent(".audit-issues.json")),
            conflictPolicyDefaults: defaults,
            renameJournalStore: LocalRenameJournalStore(directoryURL: directory.appendingPathComponent(".audit-journal")),
            renameJournalAutoClassification: false
        )
        app.mutationDirectoryAccessRequester = { _ in nil }
        app.importQuickFiles(from: [url])
        for _ in 0..<100 where app.activeQuickImportTaskCount != 0 {
            try await Task.sleep(for: .milliseconds(40))
        }
        precondition(app.files.count == 1)
        let template = "{{title}}"
        let text = MetadataExchangePlanner.makeTextExportPlan(template: template, targetFiles: app.files)
        let csv = MetadataExchangePlanner.makeCSVExportPlan(template: template, includeHeaderRow: false, targetFiles: app.files)
        let textImport = MetadataExchangePlanner.makeTextImportPlan(template: template, sourceText: text.outputText,
            targetFiles: app.files, clearBlankImportedValues: false, projector: pipeline)
        let csvImport = MetadataExchangePlanner.makeCSVImportPlan(template: template, sourceText: csv.outputText,
            firstRowIsHeader: false, targetFiles: app.files, clearBlankImportedValues: false, projector: pipeline)
        let removals: (MetadataExchangeImportPlan) -> [Bool] = { $0.rows.flatMap(\.changes).map(\.isExplicitRemoval) }
        print("marker", url.lastPathComponent, "initial", String(reflecting: app.files[0].title),
              "text", String(reflecting: text.outputText), "text removal", removals(textImport),
              "CSV", String(reflecting: csv.outputText), "CSV removal", removals(csvImport))
        let result = await app.applyMetadataExchangeWriteEntries(textImport.writeEntries)
        print("marker result", result?.succeeded as Any, "stored", try pipeline.rawMetadataValueMap(for: url)["TITLE"] as Any)
    }

    @MainActor
    static func probeReplacementImport(at url: URL) async throws {
        let file = try await AudioFile(url: url)
        let store = MetadataFilenameToolStore(debounceInterval: .zero)
        let mode = MetadataConverterMode.csvToMetadata
        store.present(targetFileIDs: [file.id])
        store.refresh(files: [file], filesRevision: UUID(), projector: TagLibAudioMetadataPipeline())
        store.selectMode(mode)
        store.updateTemplate("{{title}}", for: mode)
        store.setFirstCSVRowIsHeader(false)
        store.setExternalSource("First reviewed document", for: mode)
        await store.waitForPlanSettlement()
        precondition(store.displayImportPlan(for: mode).canApply)
        let replacement = url.deletingLastPathComponent().appendingPathComponent("missing-replacement.csv")
        store.loadExternalTextFile(from: replacement, for: mode) { candidate in
            try await Task.sleep(for: .milliseconds(600))
            return try await MetadataExchangeExternalTextFileLoader.load(from: candidate)
        }
        let during = store.beginDispatch(for: mode)
        if let during { _ = store.finishDispatch(during) }
        for _ in 0..<100 where store.externalFileError == nil {
            try await Task.sleep(for: .milliseconds(40))
        }
        let after = store.beginDispatch(for: mode)
        if let after { _ = store.finishDispatch(after) }
        print("replacement", "dispatch while loading", during != nil,
              "load failed", store.externalFileError as Any, "dispatch after failure", after != nil,
              "captured values", after?.result.csvImportPlan?.writeEntries.first?.previewValues as Any)
    }

    @MainActor
    static func probeMusicBrainz(at url: URL) async throws {
        let directory = url.deletingLastPathComponent()
        let defaults = InMemoryAuditDefaults()
        let pipeline = TagLibAudioMetadataPipeline()
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [AuditMusicBrainzResponse.self]
        let client = MusicBrainzClient(session: URLSession(configuration: configuration))
        let defaultApply = url.lastPathComponent.hasPrefix("default-apply")
        let releaseID = defaultApply ? AuditMusicBrainzResponse.numericReleaseID : AuditMusicBrainzResponse.releaseID
        let releaseDetail = try await client.releaseDetail(id: releaseID)
        let providerTrack = releaseDetail.media[0].tracks[0]
        precondition(providerTrack.recordingID == AuditMusicBrainzResponse.recordingID && providerTrack.id != providerTrack.recordingID)
        let recordingOnly = url.lastPathComponent.hasPrefix("recording-only")
        let release = recordingOnly ? recordingOnlyAuditRelease(from: providerTrack) : releaseDetail
        let track = release.media[0].tracks[0]
        let version = try pipeline.metadataFileVersion(at: url)
        _ = try TagLibMetadataManager.applyMetadataPatch(
            MetadataPatch(fields: [.track: .integer(7), .disc: .integer(2), .musicBrainzTrackID: .text(track.recordingID)]),
            to: url, expectedVersion: version
        )
        let app = AudioViewModel(
            watchedFolderStore: WatchedFolderStore(userDefaults: defaults),
            fileAccessGrantStore: FileAccessGrantStore(userDefaults: defaults),
            metadataPipeline: pipeline,
            saveIssueLogStore: SaveIssueLogStore(fileURL: directory.appendingPathComponent(".audit-issues.json")),
            conflictPolicyDefaults: defaults,
            renameJournalStore: LocalRenameJournalStore(directoryURL: directory.appendingPathComponent(".audit-journal")),
            renameJournalAutoClassification: false
        )
        app.mutationDirectoryAccessRequester = { _ in nil }
        app.importQuickFiles(from: [url])
        for _ in 0..<100 where app.activeQuickImportTaskCount != 0 {
            try await Task.sleep(for: .milliseconds(40))
        }
        precondition(app.files.count == 1)
        let file = app.files[0]
        let fileInput = MusicBrainzFileSearchInput(id: file.id.uuidString, displayTitle: file.title,
            title: file.title, artist: file.artist, albumArtist: file.albumArtist,
            album: file.album, trackNumber: String(file.track), musicBrainzTrackID: file.musicBrainzTrackID)
        let preview = MusicBrainzTaggingPreviewBuilder.makeSingleTrackPreview(
            file: fileInput, release: release, recordingID: track.recordingID
        )!
        let store = MusicBrainzTaggingWorkbenchStore(release: release, preview: preview,
            loadedFiles: [file], browserStore: MusicBrainzBrowserStore(client: client))
        let fields: [MusicBrainzTagWriteField]
        if defaultApply {
            fields = MusicBrainzTagWriteField.allCases.filter { store.isFieldSelected($0) }
        } else if url.lastPathComponent.hasPrefix("id-only") {
            fields = [.musicBrainzTrackID]
        } else if url.lastPathComponent.hasPrefix("isrc-only") {
            fields = [.isrc]
        } else if recordingOnly {
            fields = [.discNumber]
        } else {
            fields = [.trackNumber, .musicBrainzTrackID]
        }
        precondition(fields.allSatisfy { store.isFieldSelected($0) })
        for field in MusicBrainzTagWriteField.allCases where !fields.contains(field) {
            store.setFieldSelected(false, for: field)
        }
        let plan = store.plan
        print("musicbrainz before", url.pathExtension, file.track, file.musicBrainzTrackID,
              "number from provider", track.number, "recording", track.recordingID, "release slot", track.id)
        print("musicbrainz planned", plan.rows.flatMap(\.changes).map { ($0.id, $0.localValue, $0.remoteValue, $0.willWrite) },
              "projection", plan.writeEntries.first?.reviewedWrite?.projection as Any)
        await app.applyMusicBrainzTaggingPlan(plan.writeEntries)
        let after = try TagLibMetadataManager.readSnapshot(from: url)
        print("musicbrainz after", url.pathExtension, after.basic.track, after.basic.trackNumberText,
              after.basic.musicBrainzTrackID, "disc", after.basic.disc,
              "raw ISRC", try pipeline.rawMetadataValueMap(for: url).filter { $0.key.localizedCaseInsensitiveContains("isrc") || $0.key == "TSRC" },
              "status", app.metadataWriteHUD?.subtitle as Any)
    }

    // Reproduces the synthetic shape assembled by the private SwiftUI fallback.
    static func recordingOnlyAuditRelease(
        from track: MusicBrainzReleaseDetail.Medium.Track
    ) -> MusicBrainzReleaseDetail {
        let recording = MusicBrainzReleaseDetail.Medium.Track(
            id: track.recordingID, number: "", title: track.title, artistCredit: track.artistCredit,
            durationMilliseconds: track.durationMilliseconds, recordingID: track.recordingID, isrcs: track.isrcs
        )
        let syntheticMedium = MusicBrainzReleaseDetail.Medium(
            id: "recording-only-medium", title: "", format: "", trackCount: 1, discIDs: [], tracks: [recording]
        )
        return MusicBrainzReleaseDetail(
            id: "", title: "", artistCredit: track.artistCredit, date: "", country: "", status: "",
            barcode: "", packaging: "", asin: "", quality: "", language: "", script: "",
            annotation: "", genres: [], tags: [], releaseGroupTitle: "", releaseGroupID: "",
            releaseGroupPrimaryType: "", releaseGroupSecondaryTypes: [], labels: [],
            media: [syntheticMedium], selectionMatchPreview: nil
        )
    }

    @MainActor
    static func probeWAVTrack(at url: URL) async throws {
        let pipeline = TagLibAudioMetadataPipeline()
        let file = try await pipeline.loadAudioFile(at: url, id: UUID())
        let initialRaw = try pipeline.rawMetadataValueMap(for: url)
        var edit = SingleFileEditModel(from: file)
        edit.setTrackNumberFieldText("8")
        do {
            let result = try pipeline.writeMetadata(MetadataEditPayload(edit, comparedTo: file),
                                                    to: url, expectedVersion: file.metadataFileVersion)
            let reloaded = try await pipeline.loadAudioFile(at: url, id: file.id)
            print("WAV track", url.lastPathComponent, "initial", file.track, "raw", initialRaw,
                  "result", reloaded.track, result.warnings)
        } catch {
            print("WAV track", url.lastPathComponent, "initial", file.track, "raw", initialRaw, "error", error)
        }
    }

    @MainActor
    static func probeMP4Title(at url: URL) async throws {
        let titleAtom = "©nam"
        let alternateAtom = "----:com.apple.iTunes:TITLE"
        try TagLibMetadataManager.writeStructuredMetadataWithVerification(.init(mp4Atoms: [
            .init(key: titleAtom, type: "stringList", value: "Native Title", values: ["Native Title"]),
            .init(key: alternateAtom, type: "stringList", value: "Alternate Title", values: ["Alternate Title"]),
        ]), to: url)

        let directory = url.deletingLastPathComponent()
        let defaults = InMemoryAuditDefaults()
        let pipeline = TagLibAudioMetadataPipeline()
        let app = AudioViewModel(
            watchedFolderStore: WatchedFolderStore(userDefaults: defaults),
            fileAccessGrantStore: FileAccessGrantStore(userDefaults: defaults),
            metadataPipeline: pipeline,
            saveIssueLogStore: SaveIssueLogStore(fileURL: directory.appendingPathComponent(".audit-issues.json")),
            conflictPolicyDefaults: defaults,
            renameJournalStore: LocalRenameJournalStore(directoryURL: directory.appendingPathComponent(".audit-journal")),
            renameJournalAutoClassification: false
        )
        app.mutationDirectoryAccessRequester = { _ in nil }
        app.importQuickFiles(from: [url])
        let importDeadline = ContinuousClock.now + .seconds(8)
        while app.activeQuickImportTaskCount > 0, ContinuousClock.now < importDeadline {
            try await Task.sleep(for: .milliseconds(20))
        }
        guard let file = app.files.first else {
            throw CocoaError(.fileReadUnknown)
        }
        app.setSelectedAudioIDs([file.id])
        if url.lastPathComponent.hasPrefix("unrelated") {
            app.edit?.comment = "Independent comment"
        } else {
            app.edit?.title = "Revised Native Title"
        }
        app.saveInspectorEdits()
        let deadline = ContinuousClock.now + .seconds(8)
        while app.metadataSaveProgress != nil, ContinuousClock.now < deadline {
            try await Task.sleep(for: .milliseconds(20))
        }

        let after = try TagLibMetadataManager.readSnapshot(from: url)
        let titleAtoms = after.structured.mp4Atoms.filter { $0.key == titleAtom || $0.key == alternateAtom }
        print("MP4 Title", url.lastPathComponent, "initial", file.title,
              "status", app.metadataWriteHUD?.subtitle as Any,
              "surviving", titleAtoms.map { ($0.key, $0.values) }, "comment", after.basic.comment)
    }

    @MainActor
    static func probeMP4Grouping(at url: URL) async throws {
        let canonical = "----:com.apple.iTunes:GROUPING"
        let alternate = "----:com.apple.iTunes:Grouping"
        let includesAlternate = url.lastPathComponent.hasPrefix("mixed")
        var atoms = [
            StructuredMP4Atom(key: canonical, type: "stringList", value: "Canonical", values: ["Canonical"])
        ]
        if includesAlternate {
            atoms.append(.init(key: alternate, type: "stringList", value: "Alternate", values: ["Alternate"]))
        }
        try TagLibMetadataManager.writeStructuredMetadataWithVerification(.init(mp4Atoms: atoms), to: url)

        let pipeline = TagLibAudioMetadataPipeline()
        let original = try await pipeline.loadAudioFile(at: url, id: UUID())
        let store = MetadataEditorStore(metadataPipeline: pipeline)
        store.present(targetFiles: [original])
        let deadline = ContinuousClock.now + .seconds(5)
        while !store.isEditable, ContinuousClock.now < deadline {
            try await Task.sleep(for: .milliseconds(10))
        }
        let key = MetadataEditorDraftKey.MP4StorageKey.canonicalGrouping.draftKey
        store.selectedRowIDs = [.init(key: key, format: "mp4")]
        let result = store.deleteSelectedField()

        let before = try Data(contentsOf: url)
        var inspector = SingleFileEditModel(from: original)
        inspector.grouping = ""
        var writeError: String?
        do {
            _ = try pipeline.writeMetadata(MetadataEditPayload(inspector, comparedTo: original),
                                           to: url, expectedVersion: original.metadataFileVersion)
        } catch {
            writeError = String(describing: error)
        }
        let after = try TagLibMetadataManager.readSnapshot(from: url)
        let surviving = after.structured.mp4Atoms.filter { $0.key == canonical || $0.key == alternate }
        let bytesChanged = try before != Data(contentsOf: url)
        print("MP4 Grouping", url.lastPathComponent, "initial", original.grouping,
              "editor delete", result, "inspector error", writeError as Any,
              "surviving", surviving.map { ($0.key, $0.values) }, "bytes changed", bytesChanged)
    }

    static func probeMusicBrainzQuery() async throws {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [AuditMusicBrainzResponse.self]
        let client = MusicBrainzClient(session: URLSession(configuration: configuration))
        let query = MusicBrainzSearchQuery(mode: .file, musicBrainzTrackID: AuditMusicBrainzResponse.recordingID)
        let result = try await client.searchFiles(matching: query, limit: 20)
        print("recording-only stored ID search returned", result.count, "recordings")
    }

    @MainActor
    static func probeMusicBrainzCancellation() async throws {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [AuditMusicBrainzUnavailableResponse.self]
        let session = URLSession(configuration: configuration)
        let client = MusicBrainzClient(session: session)
        let store = MusicBrainzBrowserStore(client: client)
        store.titleQuery = "Audit cancellation fixture"
        store.search()
        let clock = ContinuousClock()
        let deadline = clock.now.advanced(by: .seconds(12))
        while AuditMusicBrainzUnavailableResponse.count == 0, clock.now < deadline {
            try await Task.sleep(for: .milliseconds(10))
        }
        precondition(AuditMusicBrainzUnavailableResponse.count == 1 && store.isSearching)
        store.cancelSearch()
        print("cancelled search; requests already started", AuditMusicBrainzUnavailableResponse.count,
              "still loading", store.isSearching)
        AuditMusicBrainzUnavailableResponse.firstResponse.signal()
        while AuditMusicBrainzUnavailableResponse.count < 3, clock.now < deadline {
            try await Task.sleep(for: .milliseconds(20))
        }
        print("requests after first 503 and cancellation", AuditMusicBrainzUnavailableResponse.count,
              "loading", store.isSearching, "error", store.errorMessage as Any, "results", store.results)
    }

    @MainActor
    static func probeClearDiagnosticLog(in directory: URL) throws {
        let filesystem = FileManager.default
        try filesystem.createDirectory(at: directory, withIntermediateDirectories: false)
        let path = directory.path
        defer { try? filesystem.setAttributes([.posixPermissions: 0o700], ofItemAtPath: path) }
        let logURL = directory.appendingPathComponent("AuditIssueLog.json")
        let initial = SaveIssueLogStore(fileURL: logURL)
        initial.recordSingleIssue(title: "Audit warning", subtitle: "Fixture",
                                  fileName: "synthetic.flac", messages: ["Audit message"], severity: .warning)
        let bytes = try Data(contentsOf: logURL)
        precondition(initial.entries.count == 1)
        try filesystem.setAttributes([.posixPermissions: 0o500], ofItemAtPath: path)
        initial.clear()
        let afterDeniedClear = try Data(contentsOf: logURL)
        let reopened = SaveIssueLogStore(fileURL: logURL)
        print("read-only directory clear", "memory entries", initial.entries.count,
              "bytes preserved", bytes == afterDeniedClear, "reopened entries", reopened.entries.count)
        try filesystem.setAttributes([.posixPermissions: 0o700], ofItemAtPath: path)
        reopened.clear()
        print("writable control", "reopened entries", SaveIssueLogStore(fileURL: logURL).entries.count)
    }

    static func probeiTunesLink() async throws {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [AuditiTunesResponse.self]
        let client = iTunesClient(session: URLSession(configuration: configuration))
        let songLink = "https://music.apple.com/us/song/1544494392"
        let queryControl = "https://music.apple.com/us/album/25/1544491232?i=1544494392"
        for link in [songLink, queryControl] {
            let parsed = try await iTunesLinkParser.parse(link)
            let result = try await client.search(matching: iTunesSearchQuery(mode: .link, link: link), limit: 20)
            switch result {
            case .albums(let albums):
                print("iTunes link", link, "parsed", parsed, "returned album IDs", albums.map(\.id))
            case .tracks(let tracks):
                print("iTunes link", link, "parsed", parsed, "returned track IDs", tracks.map(\.id))
            }
        }
    }

    @MainActor
    static func probeiTunesIncompleteAlbum(at url: URL) async throws {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [AuditiTunesResponse.self]
        let client = iTunesClient(session: URLSession(configuration: configuration))
        let result = try await client.search(matching: iTunesSearchQuery(mode: .link,
            link: "https://music.apple.com/us/album/25/1544491232?i=1544494392"), limit: 20)
        guard case .tracks(let results) = result, let selectedTrack = results.first else {
            preconditionFailure("Expected the selected track fixture")
        }
        let file = try await AudioFile(url: url)
        let browser = iTunesBrowserStore(client: client)
        browser.seed(from: [file])
        let input = browser.seededFileInputs.first!
        for country in ["gb", "us"] {
            let detail = try await client.albumDetail(collectionID: 1_544_491_232, country: country, language: nil)
            // Match the private track detail's fallback-to-selected-track handoff.
            let track = detail.tracks.first { $0.trackID == selectedTrack.trackID } ?? selectedTrack
            let assignment = iTunesAlbumMatchAssignment(id: "\(input.id):\(track.trackID)", file: input,
                track: track, score: 1, reason: "selected iTunes track")
            let preview = iTunesAlbumMatchPreview(totalSelectedFiles: 1, matchedAssignments: [assignment],
                unmatchedFiles: [], unassignedTracks: detail.tracks.filter { $0.trackID != track.trackID }, overallScore: 1)
            let workbench = iTunesTaggingWorkbenchStore(detail: detail, preview: preview, loadedFiles: [file])
            let draft = workbench.assignments.first!
            print("iTunes album assignment", country, "expected", track.trackID, "provided", detail.tracks.map(\.trackID),
                  "initial", draft.initialTrackID as Any, "selected", draft.selectedTrackID as Any,
                  "field choices", workbench.availableFields.count, "write entries", workbench.plan.writeEntries.count)
            precondition((country == "gb") == (draft.selectedTrackID == nil))
        }
    }

    @MainActor
    static func probeFinderArtworkSize(audio: URL, artwork: URL) async throws {
        let root = audio.deletingLastPathComponent()
        let defaults = InMemoryAuditDefaults()
        let app = AudioViewModel(
            watchedFolderStore: WatchedFolderStore(userDefaults: defaults),
            fileAccessGrantStore: FileAccessGrantStore(userDefaults: defaults),
            metadataPipeline: TagLibAudioMetadataPipeline(),
            saveIssueLogStore: SaveIssueLogStore(fileURL: root.appendingPathComponent(".audit-issues.json")),
            conflictPolicyDefaults: defaults,
            renameJournalStore: LocalRenameJournalStore(directoryURL: root.appendingPathComponent(".audit-journal")),
            renameJournalAutoClassification: false
        )
        let file = try await AudioFile(url: audio)
        app.mergeQuickImportFiles([file])
        app.setSelectedAudioIDs([file.id])
        let intent = app.beginArtworkImport(for: file, source: .finder)!
        let outcome = await app.finishPickedArtworkImport(url: artwork, intent: intent, normalize: { data in
            print("Finder normalization received", data.count, "bytes; configured cap", ArtworkImageNormalizer.maximumInputByteCount)
            return try await ArtworkTransferNormalization.live(data)
        })
        print("Finder artwork", outcome as Any, "issue", app.metadataWriteHUD?.subtitle as Any,
              "draft action", app.edit?.artworkEditAction as Any)
    }

    @MainActor
    static func probeProviderSpelling(at url: URL) async throws {
        let package = TagLibAudioMetadataPipeline()
        let version = try package.metadataFileVersion(at: url)
        _ = try TagLibMetadataManager.applyMetadataPatch(
            MetadataPatch(fields: [.title: .text("Audit song"), .artist: .text("Beyonce")]),
            to: url, expectedVersion: version
        )
        let file = try await AudioFile(url: url)

        let musicBrainzConfig = URLSessionConfiguration.ephemeral
        musicBrainzConfig.protocolClasses = [AuditMusicBrainzResponse.self]
        let musicBrainz = MusicBrainzClient(session: URLSession(configuration: musicBrainzConfig))
        let release = try await musicBrainz.releaseDetail(id: AuditMusicBrainzResponse.releaseID)
        let input = MusicBrainzFilenameFallbackResolver.makeSearchInput(for: file)
        let preview = MusicBrainzTaggingPreviewBuilder.makeSingleTrackPreview(
            file: input, release: release, recordingID: AuditMusicBrainzResponse.recordingID
        )!
        let workbench = MusicBrainzTaggingWorkbenchStore(
            release: release, preview: preview, loadedFiles: [file], browserStore: MusicBrainzBrowserStore(client: musicBrainz)
        )
        for field in MusicBrainzTagWriteField.allCases where field != .artist {
            workbench.setFieldSelected(false, for: field)
        }
        let mbPlan = workbench.plan
        print("MusicBrainz Artist", mbPlan.rows.flatMap(\.changes).map { ($0.localValue, $0.remoteValue, $0.willWrite) },
              "write count", mbPlan.writeEntries.count)

        let iTunesConfig = URLSessionConfiguration.ephemeral
        iTunesConfig.protocolClasses = [AuditiTunesResponse.self]
        let iTunes = iTunesClient(session: URLSession(configuration: iTunesConfig))
        let detail = try await iTunes.albumDetail(collectionID: 1_544_491_232, country: "us", language: nil)
        let browser = iTunesBrowserStore(client: iTunes)
        browser.seed(from: [file])
        let fileInput = browser.seededFileInputs.first!
        let track = detail.tracks.first!
        let match = iTunesAlbumMatchAssignment(id: fileInput.id, file: fileInput, track: track,
            score: 100, reason: "Audit fixture")
        let itPreview = iTunesAlbumMatchPreview(totalSelectedFiles: 1, matchedAssignments: [match],
            unmatchedFiles: [], unassignedTracks: [], overallScore: 100)
        let itWorkbench = iTunesTaggingWorkbenchStore(detail: detail, preview: itPreview, loadedFiles: [file])
        for field in iTunesTagWriteField.allCases where field != .artist {
            itWorkbench.setFieldSelected(false, for: field)
        }
        let itPlan = itWorkbench.plan
        print("iTunes Artist", itPlan.rows.flatMap(\.changes).map { ($0.localValue, $0.remoteValue, $0.willWrite) },
              "write count", itPlan.writeEntries.count)
    }

    static func probeCSVPositionScale() {
        let clock = ContinuousClock()
        for count in [1_000, 2_000, 4_000, 8_000, 16_000] {
            let files = (0..<count).map { index in
                AudioFile(id: UUID(), url: URL(fileURLWithPath: "/audit/track-\(index).flac"),
                          title: "", artist: "", album: "", composer: "", genre: "", comment: "",
                          track: 0, trackTotal: 0, disc: 0, discTotal: 0,
                          trackNumberText: "", discNumberText: "", year: "", albumArtist: "", releaseDate: "",
                          isrc: "", barcode: "", itunesAlbumID: "", itunesArtistID: "", itunesCatalogID: "",
                          musicBrainzArtistID: "", musicBrainzAlbumID: "", musicBrainzTrackID: "",
                          musicBrainzReleaseGroupID: "", publisher: "", copyright: "", credits: "",
                          lyricist: "", remixer: "", producer: "", engineer: "", language: "", mediaType: "",
                          releaseType: "", catalogNumber: "", releaseCountry: "", contentAdvisory: nil,
                          duration: 90, bitrate: 0, sampleRate: 0, channels: 0, format: "FLAC", artworkData: nil)
            }
            let csv = (0..<count).map { "Audit title \($0)" }.joined(separator: "\n")
            let start = clock.now
            let plan = MetadataExchangePlanner.makeCSVImportPlan(template: "{{title}}", sourceText: csv,
                firstRowIsHeader: false, targetFiles: files, clearBlankImportedValues: false)
            let elapsed = start.duration(to: clock.now)
            precondition(plan.validationMessage == nil && plan.rows.count == count)
            print("positional preview", count, "rows", elapsed, "first", plan.rows.first!.externalRecord,
                  "last", plan.rows.last!.externalRecord)
        }
    }

    static func probeSnapshotScale(at url: URL) async throws {
        let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize
        let clock = ContinuousClock()
        for _ in 0..<3 {
            let start = clock.now
            let withoutToken = try TagLibMetadataManager.readSnapshot(from: url, includingAudioContent: false)
            let afterSnapshot = clock.now
            let withToken = try TagLibMetadataManager.readSnapshot(from: url, includingAudioContent: true)
            let afterIdentity = clock.now
            let inventory = try TagLibMetadataManager.numberingInventory(at: url)
            let afterInventory = clock.now
            let exactFile = try await AudioFile(url: url)
            let loadedDuration = await exactFile.duration
            print("snapshot scale", size as Any, "plain", start.duration(to: afterSnapshot),
                  "with identity", afterSnapshot.duration(to: afterIdentity),
                  "inventory", afterIdentity.duration(to: afterInventory),
                  "full app", afterInventory.duration(to: clock.now),
                  "baseline has token", withoutToken.audioContentIdentity != nil,
                  "loaded token", withToken.audioContentIdentity != nil,
                  "same revision", withToken.fileVersion == inventory.fileVersion,
                  "duration", loadedDuration)
        }
    }

    @MainActor
    static func probeMonitorOrder(at root: URL) async throws {
        let oldDirectory = root.appendingPathComponent("old", isDirectory: true)
        let newDirectory = root.appendingPathComponent("new", isDirectory: true)
        for directory in [oldDirectory, newDirectory] {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: false)
        }

        let controller = DirectoryMonitorController(rootURL: root, limit: 10) { _ in }
        let startOlderReconcile = DispatchSemaphore(value: 0)
        let submittedOlderReconcile = DispatchSemaphore(value: 0)
        let oldParent = Task.detached {
            let oldResult = await Task.detached {
                submittedOlderReconcile.signal()
                precondition(startOlderReconcile.wait(timeout: .now() + .seconds(8)) == .success)
                return controller.reconcile(directories: [oldDirectory])
            }.value
            return (Task.isCancelled, oldResult)
        }
        precondition(submittedOlderReconcile.wait(timeout: .now() + .seconds(8)) == .success)
        oldParent.cancel()
        let newer = await Task.detached {
            controller.reconcile(directories: [newDirectory])
        }.value
        startOlderReconcile.signal()
        let (cancelled, older) = await oldParent.value
        let live = controller.snapshot()
        print("new request bindings", newer.bindings.map { $0.url.lastPathComponent },
              "then stale bindings", live.bindings.map { $0.url.lastPathComponent },
              "cancelled parent", cancelled, "stale assigned later generation",
              older.reconciliationGeneration > newer.reconciliationGeneration)
        controller.stop()

        let fileSystem = AuditDelayedMonitorFileSystem()
        let contended = DirectoryMonitorController(rootURL: root, limit: 10, fileSystem: fileSystem) { _ in }
        let reconcile = Task.detached {
            contended.reconcile(directories: [])
        }
        precondition(fileSystem.entered.wait(timeout: .now() + .seconds(8)) == .success)
        DispatchQueue.global().asyncAfter(deadline: .now() + .milliseconds(400)) {
            fileSystem.release.signal()
        }
        let clock = ContinuousClock()
        let start = clock.now
        let result = contended.snapshot()
        print("main actor snapshot wait", start.duration(to: clock.now), "bindings", result.activeDirectoryCount)
        _ = await reconcile.value
        contended.stop()
    }

    @MainActor
    static func probeLibraryLoad(at rootURL: URL, cap: Int) async throws {
        let files = try FileManager.default.contentsOfDirectory(at: rootURL, includingPropertiesForKeys: nil)
            .filter { $0.pathExtension == "flac" }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
            .prefix(cap)
        let defaults = InMemoryAuditDefaults()
        let app = AudioViewModel(
            watchedFolderStore: WatchedFolderStore(userDefaults: defaults),
            fileAccessGrantStore: FileAccessGrantStore(userDefaults: defaults),
            metadataPipeline: TagLibAudioMetadataPipeline(),
            saveIssueLogStore: SaveIssueLogStore(fileURL: rootURL.appendingPathComponent(".audit-issues.json")),
            conflictPolicyDefaults: defaults,
            renameJournalStore: LocalRenameJournalStore(directoryURL: rootURL.appendingPathComponent(".audit-journal")),
            renameJournalAutoClassification: false
        )
        let clock = ContinuousClock()
        let start = clock.now
        app.importQuickFiles(from: Array(files))
        for iteration in 0..<120 where app.activeQuickImportTaskCount != 0 {
            if iteration.isMultiple(of: 20) {
                let diagnostics = app.quickImportDiagnostics()
                auditLog("library progress \(iteration) intake \(diagnostics.metrics.acceptedCount) published \(diagnostics.metrics.publishedRowCount) failures \(diagnostics.metrics.rejectedReadCount)")
            }
            try await Task.sleep(for: .milliseconds(250))
        }
        let displayBytes = app.files.reduce(0) { $0 + ($1.artworkData?.count ?? 0) }
        let conflictBytes = app.files.reduce(0) { total, file in
            total + (file.metadataConflictBaseline?.structured.artwork.reduce(0) {
                $0 + $1.data.count
            } ?? 0)
        }
        var usage = rusage()
        let result = getrusage(RUSAGE_SELF, &usage)
        auditLog("library \(app.files.count) of \(files.count) elapsed \(start.duration(to: clock.now)) display artwork bytes \(displayBytes) conflict artwork bytes \(conflictBytes) peak RSS \(result == 0 ? usage.ru_maxrss : -1)")
    }

    static func probeSlowHead(at rootURL: URL) async throws {
        let files = try FileManager.default.contentsOfDirectory(at: rootURL, includingPropertiesForKeys: nil)
            .filter { $0.pathExtension == "flac" }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
            .prefix(64)
        precondition(files.count == 64)
        let state = AuditLoadOrderState()
        let inputs = files.enumerated().map { index, url in
            AudioFileLoadInput(index: index, url: url, id: UUID(), previousFile: nil, expected: nil)
        }
        let load = Task {
            await AudioViewModel.loadAudioFiles(
                inputs: inputs, metadataPipeline: AuditDelayedLoadPipeline(head: inputs[0].url, state: state),
                policy: .production, onBatchLoaded: { await state.recordPublication(of: $0.count) }
            )
        }
        for _ in 0..<100 where await state.completedReads < inputs.count - 1 {
            try await Task.sleep(for: .milliseconds(40))
        }
        print("slow head while held", await state.completedReads, "reads", await state.publishedRows, "rows")
        await state.release()
        let outcome = await load.value
        print("slow head released", outcome.outcomes.filter { $0.file != nil }.count,
              "verified outcomes", await state.publishedRows, "rows")
    }

    static func auditLog(_ message: String) {
        try? FileHandle.standardError.write(contentsOf: Data((message + "\n").utf8))
    }

    @MainActor
    static func probeWatchedFolder(at rootURL: URL) async throws {
        let defaults = InMemoryAuditDefaults()
        let folderStore = WatchedFolderStore(userDefaults: defaults)
        let folder = try folderStore.makeFolder(from: rootURL)
        precondition(folderStore.saveFolders([folder]))
        var discoveryErrors = 0
        let enumerator = FileManager.default.enumerator(
            at: rootURL, includingPropertiesForKeys: [.isDirectoryKey], options: [.skipsHiddenFiles]
        ) { _, _ in
            discoveryErrors += 1
            return true
        }
        let readableFiles = (enumerator?.allObjects as? [URL] ?? []).filter { $0.pathExtension == "flac" }
        print("direct enumeration", readableFiles.map(\.lastPathComponent), "errors", discoveryErrors)

        let app = AudioViewModel(
            watchedFolderStore: folderStore,
            fileAccessGrantStore: FileAccessGrantStore(userDefaults: defaults),
            metadataPipeline: TagLibAudioMetadataPipeline(),
            saveIssueLogStore: SaveIssueLogStore(fileURL: rootURL.appendingPathComponent(".audit-issues.json")),
            conflictPolicyDefaults: defaults,
            renameJournalStore: LocalRenameJournalStore(directoryURL: rootURL.appendingPathComponent(".audit-journal")),
            renameJournalAutoClassification: false
        )
        app.setSidebarSelection(.watchedFolder(folder.id))
        for _ in 0..<100 {
            if let status = app.directoryMonitoringStatuses[folder.id] {
                print("watch scan errors", status.scanFailureCount, "visible files", app.files.map { $0.url.lastPathComponent })
                if status.scanFailureCount > 0 || !app.files.isEmpty { return }
            }
            try await Task.sleep(for: .milliseconds(40))
        }
        print("watch scan timed out")
    }

    @MainActor
    static func probeRenameSymlink(at source: URL) async throws {
        let file = try await AudioFile(url: source)
        let destination = source.deletingLastPathComponent().appendingPathComponent("Audit Target.\(source.pathExtension)")
        let manager = FileManager.default
        for target in [source, source.deletingLastPathComponent().appendingPathComponent("missing.flac")] {
            try manager.createSymbolicLink(at: destination, withDestinationURL: target)
            do {
                let plan = makeFileRenamePlan(template: "Audit Target", targetFiles: [file])
                let exists = (try LocalRenameFileSystem().entryIdentityIfPresent(at: destination)) != nil
                print("rename link target", target.lastPathComponent, "entry present", exists,
                      "preview", plan.rows.map(\.status), "operations", plan.operations.count)
                try manager.removeItem(at: destination)
            }
        }
    }

    @MainActor
    static func probeRenameStaleMembership(at directory: URL) async throws {
        let sourceURL = directory.appendingPathComponent("source.flac")
        let retiredURL = directory.appendingPathComponent("retired.flac")
        let defaults = InMemoryAuditDefaults()
        let app = AudioViewModel(
            watchedFolderStore: WatchedFolderStore(userDefaults: defaults),
            fileAccessGrantStore: FileAccessGrantStore(userDefaults: defaults),
            metadataPipeline: TagLibAudioMetadataPipeline(),
            saveIssueLogStore: SaveIssueLogStore(fileURL: directory.appendingPathComponent(".audit-issues.json")),
            conflictPolicyDefaults: defaults,
            renameJournalStore: LocalRenameJournalStore(directoryURL: directory.appendingPathComponent(".audit-journal")),
            renameJournalAutoClassification: false
        )
        app.mutationDirectoryAccessRequester = { _ in nil }
        app.importQuickFiles(from: [sourceURL, retiredURL])
        for _ in 0..<100 where app.activeQuickImportTaskCount != 0 {
            try await Task.sleep(for: .milliseconds(40))
        }
        precondition(app.files.count == 2)
        let source = app.files.first { $0.url.lastPathComponent == sourceURL.lastPathComponent }!
        try FileManager.default.removeItem(at: retiredURL)
        let plan = makeFileRenamePlan(template: "retired", targetFiles: [source])
        let result = await app.renameFiles(using: plan)
        print("rename stale", result.renamed, result.failureMessage as Any,
              "visible", app.files.map { ($0.id, $0.url.lastPathComponent) },
              "index issues", app.quickImportDiagnostics().consistencyIssues)
    }

    @MainActor
    static func probeLyricsMatch() {
        let local = LRCLIBSearchQuery(
            trackName: "Example Song", artistName: "Example Artist",
            albumName: "Studio Album", durationSeconds: nil
        )
        let candidates = ["Live Album", "Radio Edit"].enumerated().map { index, album in
            LRCLIBLyricsCandidate(
                id: index + 1, name: nil, trackName: local.trackName, artistName: local.artistName,
                albumName: album, duration: nil, instrumental: false, plainLyrics: nil,
                syncedLyrics: index == 0 ? "[00:18.00]First line" : "[00:03.00]First line"
            )
        }
        let ranked = LRCLIBCandidateRanker.rankedCandidates(candidates, for: local)
        print("lyrics candidates", ranked.map {
            ($0.id, $0.score, LRCLIBCandidateRanker.isHighConfidenceAutoMatch($0.candidate, for: local))
        })
    }

    @MainActor
    static func probeLyricsWrite(at url: URL) async throws {
        let root = url.deletingLastPathComponent()
        let defaults = InMemoryAuditDefaults()
        let pipeline = TagLibAudioMetadataPipeline()
        let file = try await pipeline.loadAudioFile(at: url, id: UUID())
        let app = AudioViewModel(
            watchedFolderStore: WatchedFolderStore(userDefaults: defaults),
            fileAccessGrantStore: FileAccessGrantStore(userDefaults: defaults),
            metadataPipeline: pipeline,
            saveIssueLogStore: SaveIssueLogStore(fileURL: root.appendingPathComponent(".audit-issues.json")),
            conflictPolicyDefaults: defaults,
            renameJournalStore: LocalRenameJournalStore(directoryURL: root.appendingPathComponent(".audit-journal")),
            renameJournalAutoClassification: false
        )
        app.mutationDirectoryAccessRequester = { _ in nil }
        app.mergeQuickImportFiles([file])
        let store = LRCLIBLyricsBrowserStore(client: AuditLyricsClient())
        store.seed(from: [file])
        store.searchCurrentFile()
        let searchDeadline = ContinuousClock.now + .seconds(5)
        while store.searchState == .searching, ContinuousClock.now < searchDeadline {
            try await Task.sleep(for: .milliseconds(10))
        }
        precondition(store.searchState == .loaded, "Expected successful fixture lookup")

        let before = try pipeline.rawMetadataValueMap(for: url)
        precondition(store.startManualApply(writer: app), "Expected reviewed write admission")
        let writeDeadline = ContinuousClock.now + .seconds(10)
        while store.isOperationActive || store.hasDrainingOperations {
            precondition(ContinuousClock.now < writeDeadline, "Lyrics operation did not drain")
            try await Task.sleep(for: .milliseconds(10))
        }
        let after = try pipeline.rawMetadataValueMap(for: url)
        var expected = before
        expected["LYRICS"] = [AuditLyricsClient.syncedLyrics]
        let changedKeys = Set(before.keys).union(after.keys).filter { before[$0] != after[$0] }.sorted()
        print("lyrics write", url.lastPathComponent, "candidate", store.appliedCandidateID as Any,
              "changed keys", changedKeys, "exact raw-map delta", after == expected)
        precondition(store.appliedCandidateID == 1 && after == expected, "Unexpected persisted lyrics or metadata delta")
    }

    @MainActor
    static func probeNumberText(at url: URL) async throws {
        try TagLibMetadataManager.applyMetadataPatch(
            MetadataPatch(numberText: MetadataNumberTextPatch(trackNumberText: "7/12")),
            to: url, expectedVersion: TagLibMetadataManager.fileVersion(at: url)
        )
        let file = try await AudioFile(url: url)
        var edit = SingleFileEditModel(from: file)
        edit.setTrackNumberFieldText("07")
        guard let write = ReviewedMetadataWriteFactory.semanticWrite(edit: edit, comparedTo: file) else {
            preconditionFailure("Expected a reviewed write from the real fixture.")
        }
        print("number text", file.trackNumberText.debugDescription, "draft",
              edit.trackNumberText.debugDescription, "dirty", edit.hasUnsavedChanges(comparedTo: file),
              "requested fields", write.projection.requestedFields, "app would no-op", write.isNoOp)
        let result = try TagLibMetadataManager.applyMetadataPatch(
            MetadataPatch(numberText: MetadataNumberTextPatch(trackNumberText: edit.trackNumberText)),
            to: url, expectedVersion: TagLibMetadataManager.fileVersion(at: url)
        )
        let readback = try TagLibMetadataManager.readSnapshot(from: url)
        print("independent package text write", readback.basic.trackNumberText.debugDescription,
              result.commitStatus, result.warnings)
    }

    @MainActor
    static func probeMetadata(at url: URL) async throws {
        let clock = ContinuousClock()
        let start = clock.now
        let original = try await AudioFile(url: url)
        let appRead = start.duration(to: clock.now)
        let before = try TagLibMetadataManager.readSnapshot(from: url, includingAudioContent: true)
        guard let version = before.fileVersion else {
            preconditionFailure("Expected version for \(url.lastPathComponent)")
        }
        print("load", url.lastPathComponent, "elapsed", appRead, "audio identity",
              before.audioContentIdentity != nil, "display title", original.title.debugDescription,
              "duration", original.duration)
        do {
            let result = try TagLibMetadataManager.applyMetadataPatch(
                MetadataPatch(fields: [.title: .text("Independent audit title")]),
                to: url, expectedVersion: version
            )
            let after = try TagLibMetadataManager.readSnapshot(from: url, includingAudioContent: true)
            print("save", url.lastPathComponent, after.basic.title.debugDescription,
                  "audio identity equal",
                  before.audioContentIdentity.map { $0 == after.audioContentIdentity } as Any,
                  "commit", result.commitStatus, "warnings", result.warnings)
        } catch {
            print("save rejected", url.lastPathComponent, error.localizedDescription)
        }
    }
}

private struct AuditLyricsClient: LRCLIBLyricsSearching {
    static let syncedLyrics = "[00:01.00]Independent audit lyrics"

    @MainActor
    func search(matching query: LRCLIBSearchQuery, limit: Int) async throws -> [LRCLIBLyricsCandidate] {
        [LRCLIBLyricsCandidate(
            id: 1, name: nil, trackName: query.trackName, artistName: query.artistName,
            albumName: query.albumName, duration: query.durationSeconds.map(Double.init),
            instrumental: false, plainLyrics: nil, syncedLyrics: Self.syncedLyrics
        )]
    }
}

private nonisolated struct AuditNoScope: QuickImportScopeAccessing {
    func startAccessingScope(for url: URL) -> Bool { false }
    func stopAccessingScope(for url: URL) {}
}

private actor AuditLoadOrderState {
    private(set) var completedReads = 0
    private(set) var publishedRows = 0
    private var wait: CheckedContinuation<Void, Never>?
    private var isReleased = false

    func holdHead() async {
        guard !isReleased else { return }
        await withCheckedContinuation { wait = $0 }
    }

    func release() {
        isReleased = true
        wait?.resume()
        wait = nil
    }

    func recordRead() { completedReads += 1 }
    func recordPublication(of count: Int) { publishedRows += count }
}

private nonisolated struct AuditDelayedLoadPipeline: AudioMetadataPipeline {
    let head: URL
    let state: AuditLoadOrderState

    func loadAudioFile(at url: URL, id: UUID) async throws -> AudioFile {
        if url == head { await state.holdHead() }
        let file = try await AudioFile(url: url, id: id)
        await state.recordRead()
        return file
    }

    func rawMetadataDumpText(for url: URL) -> String? { nil }
    func rawMetadataValueMap(for url: URL) throws -> RawMetadataValueMap { throw CocoaError(.featureUnsupported) }
    func writeMetadata(_ edit: MetadataEditPayload, to url: URL, expectedVersion: MetadataFileVersion?) throws -> AudioMetadataWriteResult {
        throw CocoaError(.featureUnsupported)
    }
    func writeRawMetadataPatch(_ patch: RawMetadataPatch, to url: URL, expectedVersion: MetadataFileVersion?) throws -> AudioMetadataWriteResult {
        throw CocoaError(.featureUnsupported)
    }
    func eraseAllMetadata(at url: URL, expectedVersion: MetadataFileVersion?) throws -> AudioMetadataWriteResult {
        throw CocoaError(.featureUnsupported)
    }
}

/// Responds to the production URLSession client from an in-memory data fixture.
/// No outgoing request can pass through this ephemeral session.
private final class AuditMusicBrainzResponse: URLProtocol, @unchecked Sendable {
    nonisolated static let releaseID = "11111111-1111-4111-8111-111111111111"
    nonisolated static let numericReleaseID = "11111111-1111-4111-8111-111111111112"
    nonisolated static let recordingID = "22222222-2222-4222-8222-222222222222"
    nonisolated static let releaseTrackID = "33333333-3333-4333-8333-333333333333"

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        guard let url = request.url else {
            client?.urlProtocol(self, didFailWithError: URLError(.unsupportedURL))
            return
        }
        if url.path == "/ws/2/recording" {
            let query = URLComponents(url: url, resolvingAgainstBaseURL: false)?
                .queryItems?.first { $0.name == "query" }?.value ?? ""
            print("recording search request clause", query)
            let matching = query.replacingOccurrences(of: "\\-", with: "-") == "rid:\"\(Self.recordingID)\""
            let result = matching ? """
                {"recordings":[{"id":"\(Self.recordingID)","title":"Audit song","score":100}]}
                """ : #"{"recordings":[]}"#
            send(result, url: url)
            return
        }
        let releaseID = url.lastPathComponent
        guard url.pathComponents.dropLast() == ["/", "ws", "2", "release"],
              [Self.releaseID, Self.numericReleaseID].contains(releaseID) else {
            client?.urlProtocol(self, didFailWithError: URLError(.unsupportedURL))
            return
        }
        let numeric = releaseID == Self.numericReleaseID
        let payload = """
            {"id":"\(releaseID)","title":"Audit release",
             "artist-credit":[{"name":"Beyoncé","artist":{"name":"Beyoncé"}}],"media":[
                {"position":1,"format":"\(numeric ? "CD" : "Vinyl")","track-count":2,"tracks":[
                    {"id":"\(Self.releaseTrackID)","title":"Audit song","number":"\(numeric ? "2" : "A2")","position":2,
                     "recording":{"id":"\(Self.recordingID)","title":"Audit song",
                                  "isrcs":["USAAA2400001","GBZZZ2400012"]}}
                ]}
            ]}
            """
        send(payload, url: url)
    }

    private func send(_ payload: String, url: URL) {
        let response = HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil,
            headerFields: ["Content-Type": "application/json"])!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Data(payload.utf8))
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}

private final class AuditMusicBrainzUnavailableResponse: URLProtocol, @unchecked Sendable {
    private static let lock = NSLock()
    private nonisolated(unsafe) static var started = 0
    static let firstResponse = DispatchSemaphore(value: 0)
    static var count: Int { lock.withLock { started } }

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        let number = Self.lock.withLock {
            Self.started += 1
            return Self.started
        }
        if number == 1 {
            _ = Self.firstResponse.wait(timeout: .now() + 10)
        }
        guard let url = request.url,
              let response = HTTPURLResponse(url: url, statusCode: 503, httpVersion: nil, headerFields: nil) else {
            client?.urlProtocol(self, didFailWithError: URLError(.badServerResponse))
            return
        }
        print("transport request", number, url.path)
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}

private final class AuditiTunesResponse: URLProtocol, @unchecked Sendable {
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        guard let url = request.url, url.path == "/lookup" else {
            client?.urlProtocol(self, didFailWithError: URLError(.unsupportedURL))
            return
        }
        let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
        let lookupID = items.first { $0.name == "id" }?.value
        print("iTunes lookup", items.map { ($0.name, $0.value ?? "") })
        let album = #"{"wrapperType":"collection","collectionId":1544491232,"collectionName":"Audit album","artistName":"Beyoncé"}"#
        let track = #"{"wrapperType":"track","kind":"song","collectionId":1544491232,"trackId":1544494392,"collectionName":"Audit album","trackName":"Audit song","artistName":"Beyoncé"}"#
        let country = items.first { $0.name == "country" }?.value
        let alternateTrack = track.replacingOccurrences(of: "1544494392", with: "1544494391")
        let results = lookupID == "1544491232" ? [album, country == "gb" ? alternateTrack : track] : [track]
        let json = """
            {"resultCount":\(results.count),"results":[\(results.joined(separator: ","))]}
            """
        let response = HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil,
            headerFields: ["Content-Type": "application/json"])!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Data(json.utf8))
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}

private final class AuditDelayedMonitorFileSystem: DirectoryMonitorFileSystem, @unchecked Sendable {
    private let native = NativeDirectoryMonitorFileSystem()
    private let lock = NSLock()
    private var firstPathProbe = true
    let entered = DispatchSemaphore(value: 0)
    let release = DispatchSemaphore(value: 0)

    func openDirectoryDescriptor(at url: URL) -> CInt {
        native.openDirectoryDescriptor(at: url)
    }

    func identity(ofDescriptor descriptor: CInt) -> DirectoryMonitorIdentity? {
        native.identity(ofDescriptor: descriptor)
    }

    func identity(at url: URL) -> DirectoryMonitorIdentity? {
        let wait = lock.withLock {
            defer { firstPathProbe = false }
            return firstPathProbe
        }
        if wait {
            entered.signal()
            precondition(release.wait(timeout: .now() + .seconds(8)) == .success)
        }
        return native.identity(at: url)
    }

    func closeDescriptor(_ descriptor: CInt) {
        native.closeDescriptor(descriptor)
    }
}

// Bookmark records live only in this process during the isolated watch probe.
private final class InMemoryAuditDefaults: UserDefaults, @unchecked Sendable {
    private var values: [String: Data] = [:]

    override func data(forKey defaultName: String) -> Data? {
        values[defaultName]
    }

    override func set(_ value: Any?, forKey defaultName: String) {
        values[defaultName] = value as? Data
    }
}
