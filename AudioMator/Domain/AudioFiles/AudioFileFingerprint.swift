import Foundation

struct AudioFileFingerprint: Equatable, Hashable, Sendable {
    let normalizedPath: String
    let fileSize: UInt64
    let contentModificationDate: Date
    let fileSystemNumber: UInt64?
    let fileNumber: UInt64?

    nonisolated static func == (lhs: AudioFileFingerprint, rhs: AudioFileFingerprint) -> Bool {
        lhs.normalizedPath == rhs.normalizedPath &&
        lhs.fileSize == rhs.fileSize &&
        lhs.contentModificationDate == rhs.contentModificationDate &&
        lhs.fileSystemNumber == rhs.fileSystemNumber &&
        lhs.fileNumber == rhs.fileNumber
    }

    nonisolated func hash(into hasher: inout Hasher) {
        hasher.combine(normalizedPath)
        hasher.combine(fileSize)
        hasher.combine(contentModificationDate)
        hasher.combine(fileSystemNumber)
        hasher.combine(fileNumber)
    }

    nonisolated static func capture(at url: URL) throws -> AudioFileFingerprint {
        guard url.isFileURL, !url.path.isEmpty else {
            throw AudioFileFingerprintValidationError.unavailable(fileName: url.lastPathComponent)
        }
        // Inspect the actual directory entry. Resolving the final component
        // first would give a replacement symlink the target's fingerprint.
        let standardizedURL = url.standardizedFileURL
        let attributes = try FileManager.default.attributesOfItem(atPath: standardizedURL.path)
        guard attributes[.type] as? FileAttributeType == .typeRegular,
              let size = attributes[.size] as? NSNumber,
              let modificationDate = attributes[.modificationDate] as? Date else {
            throw AudioFileFingerprintValidationError.unavailable(fileName: url.lastPathComponent)
        }
        let normalizedURL = standardizedURL.deletingLastPathComponent().resolvingSymlinksInPath()
            .appendingPathComponent(standardizedURL.lastPathComponent)

        return AudioFileFingerprint(
            normalizedPath: normalizedURL.path.precomposedStringWithCanonicalMapping,
            fileSize: size.uint64Value,
            contentModificationDate: modificationDate,
            fileSystemNumber: (attributes[.systemNumber] as? NSNumber)?.uint64Value,
            fileNumber: (attributes[.systemFileNumber] as? NSNumber)?.uint64Value
        )
    }
}

enum AudioFileFingerprintValidationError: LocalizedError, Sendable {
    case unavailable(fileName: String)
    case changedSincePreview(fileName: String)
    case recoveryRequired(fileName: String)

    var errorDescription: String? {
        switch self {
        case .recoveryRequired:
            return String(localized: "The file couldn’t be checked after it moved. Close any open metadata tool, then choose Reload from Disk from the file’s context menu before continuing. If there are unsaved edits, you’ll be asked to discard them before reloading.")
        case .unavailable:
            return String(localized: "The file couldn’t be checked for changes. Choose Reload from Disk from its context menu before applying changes.")
        case .changedSincePreview:
            return String(localized: "The file has changed since it was last checked. The current values must be reviewed before these changes can be applied.")
        }
    }
}
