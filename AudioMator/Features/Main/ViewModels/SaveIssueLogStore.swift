import Foundation
import Combine

struct SaveIssueLogEntry: Codable, Equatable, Identifiable {
    let id: UUID
    let date: Date
    let title: String
    let summary: String
    let operation: BatchMetadataOperationKind
    let severity: Severity
    let issues: [Issue]

    enum Severity: String, Codable, Equatable {
        case warning
        case failure
    }

    struct Issue: Codable, Equatable, Identifiable {
        let id: UUID
        let fileName: String
        let messages: [String]

        init(id: UUID = UUID(), fileName: String, messages: [String]) {
            self.id = id
            self.fileName = fileName
            self.messages = messages
        }
    }

    init(
        id: UUID = UUID(),
        date: Date = Date(),
        title: String,
        summary: String,
        operation: BatchMetadataOperationKind,
        severity: Severity,
        issues: [Issue]
    ) {
        self.id = id
        self.date = date
        self.title = title
        self.summary = summary
        self.operation = operation
        self.severity = severity
        self.issues = issues
    }
}

@MainActor
final class SaveIssueLogStore: ObservableObject {
    @Published private(set) var entries: [SaveIssueLogEntry] = []
    @Published private(set) var lastClearErrorMessage: String?

    private let fileURL: URL
    private let limit: Int
    private var isPersistenceEnabled = true
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder

    convenience init(limit: Int = 200) {
        self.init(fileURL: Self.defaultFileURL(), limit: limit)
    }

    init(fileURL: URL, limit: Int = 200) {
        self.fileURL = fileURL
        self.limit = limit

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        self.encoder = encoder

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        self.decoder = decoder

        load()
    }

    func record(summary: BatchMetadataOperationSummary, date: Date = Date()) {
        guard summary.hudStyle != .success else { return }

        let sourceIssues = summary.failureIssues + summary.skippedIssues + summary.warningIssues
        guard !sourceIssues.isEmpty else { return }

        let entry = SaveIssueLogEntry(
            date: date,
            title: summary.hudTitle,
            summary: summary.hudSubtitle,
            operation: summary.operation,
            severity: summary.hudStyle == .failure ? .failure : .warning,
            issues: sourceIssues.map { issue in
                SaveIssueLogEntry.Issue(fileName: issue.fileName, messages: issue.messages)
            }
        )

        append(entry)
    }

    func recordSingleIssue(
        title: String,
        subtitle: String,
        fileName: String,
        messages: [String],
        severity: SaveIssueLogEntry.Severity,
        operation: BatchMetadataOperationKind = .write,
        date: Date = Date()
    ) {
        let trimmedMessages = messages
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        guard !trimmedMessages.isEmpty else { return }

        let entry = SaveIssueLogEntry(
            date: date,
            title: title,
            summary: subtitle,
            operation: operation,
            severity: severity,
            issues: [
                SaveIssueLogEntry.Issue(fileName: fileName, messages: trimmedMessages)
            ]
        )

        append(entry)
    }

    @discardableResult
    func clear() -> Bool {
        if isPersistenceEnabled {
            do {
                try persistEntries([])
            } catch {
                lastClearErrorMessage = String(
                    localized: "Save logs couldn’t be cleared: \(error.localizedDescription)"
                )
                return false
            }
        }
        entries = []
        lastClearErrorMessage = nil
        return true
    }

    private func append(_ entry: SaveIssueLogEntry) {
        entries.insert(entry, at: 0)

        if entries.count > limit {
            entries.removeLast(entries.count - limit)
        }

        persistBestEffort()
    }

    private func load() {
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return }

        do {
            let data = try Data(contentsOf: fileURL)
            entries = try decoder.decode([SaveIssueLogEntry].self, from: data)
        } catch {
            entries = []
            let firstQuarantineURL = fileURL.appendingPathExtension("corrupt")
            let quarantineURL = FileManager.default.fileExists(atPath: firstQuarantineURL.path)
                ? fileURL.appendingPathExtension("corrupt-\(UUID().uuidString)")
                : firstQuarantineURL
            do {
                try FileManager.default.copyItem(at: fileURL, to: quarantineURL)
            } catch {
                // Retain the unreadable original when it cannot be preserved.
                // New entries remain available in memory for this session.
                isPersistenceEnabled = false
            }
        }
    }

    private func persistBestEffort() {
        guard isPersistenceEnabled else { return }
        do {
            try persistEntries(entries)
        } catch {
            // Logging is best effort. A disk/permission failure must not trap
            // the app exactly when the user needs the failure summary.
        }
    }

    private func persistEntries(_ entriesToPersist: [SaveIssueLogEntry]) throws {
        let directory = fileURL.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let data = try encoder.encode(entriesToPersist)
        try data.write(to: fileURL, options: .atomic)
    }

    private static func defaultFileURL() -> URL {
        let baseURL = FileManager.default.urls(
            for: .applicationSupportDirectory,
            in: .userDomainMask
        ).first ?? FileManager.default.temporaryDirectory

        return baseURL
            .appendingPathComponent("AudioMator", isDirectory: true)
            .appendingPathComponent("SaveIssueLog.json")
    }
}
