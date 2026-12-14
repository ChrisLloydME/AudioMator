import Foundation

/// Raw values map one-to-one to `FileRenamePreviewStatus`; keep them aligned.
nonisolated enum FileRenameCoreStatus: String, Equatable, Sendable {
    case ready
    case unchanged
    case emptyName
    case nameTooLong
    case sourceUnavailable
    case duplicateTarget
    case existingFile

    var isIssue: Bool {
        switch self {
        case .ready, .unchanged:
            return false
        case .emptyName, .nameTooLong, .sourceUnavailable, .duplicateTarget, .existingFile:
            return true
        }
    }
}

nonisolated struct FileRenameCoreDraft<ID: Hashable>: Equatable {
    let id: ID
    let sourceKey: String?
    let destinationKey: String?
    let destinationExists: Bool
    let initialStatus: FileRenameCoreStatus

    init(
        id: ID,
        sourceKey: String?,
        destinationKey: String?,
        destinationExists: Bool,
        initialStatus: FileRenameCoreStatus
    ) {
        self.id = id
        self.sourceKey = sourceKey
        self.destinationKey = destinationKey
        self.destinationExists = destinationExists
        self.initialStatus = initialStatus
    }
}

nonisolated enum FileRenameCollisionPolicy {
    static func finalizedStatuses<ID: Hashable>(
        for drafts: [FileRenameCoreDraft<ID>]
    ) -> [ID: FileRenameCoreStatus] {
        let duplicateKeySet = duplicateDestinationKeys(in: drafts)
        let activeReadyIDs = resolveReadyIDs(from: drafts, duplicateKeySet: duplicateKeySet)
        var statuses: [ID: FileRenameCoreStatus] = [:]

        for draft in drafts {
            if
                draft.initialStatus == .ready,
                let destinationKey = draft.destinationKey,
                duplicateKeySet.contains(destinationKey)
            {
                statuses[draft.id] = .duplicateTarget
            } else if draft.initialStatus == .ready, !activeReadyIDs.contains(draft.id) {
                statuses[draft.id] = .existingFile
            } else {
                statuses[draft.id] = draft.initialStatus
            }
        }

        return statuses
    }

    private static func duplicateDestinationKeys<ID: Hashable>(
        in drafts: [FileRenameCoreDraft<ID>]
    ) -> Set<String> {
        var destinationCounts: [String: Int] = [:]

        for draft in drafts {
            guard draft.initialStatus == .ready, let destinationKey = draft.destinationKey else { continue }
            destinationCounts[destinationKey, default: 0] += 1
        }

        return Set(destinationCounts.compactMap { $0.value > 1 ? $0.key : nil })
    }

    private static func resolveReadyIDs<ID: Hashable>(
        from drafts: [FileRenameCoreDraft<ID>],
        duplicateKeySet: Set<String>
    ) -> Set<ID> {
        let renamableDrafts = drafts.filter { draft in
            guard draft.initialStatus == .ready, let destinationKey = draft.destinationKey else { return false }
            return !duplicateKeySet.contains(destinationKey)
        }

        var activeReadyIDs = Set(renamableDrafts.map(\.id))
        guard !renamableDrafts.isEmpty else { return activeReadyIDs }

        var activeSourceKeyCounts: [String: Int] = [:]
        activeSourceKeyCounts.reserveCapacity(renamableDrafts.count)
        var dependentsBySourceKey: [String: [Int]] = [:]
        dependentsBySourceKey.reserveCapacity(renamableDrafts.count)

        for (index, draft) in renamableDrafts.enumerated() {
            if Task.isCancelled { return [] }
            if let sourceKey = draft.sourceKey {
                activeSourceKeyCounts[sourceKey, default: 0] += 1
            }
            if draft.destinationExists,
               let sourceKey = draft.sourceKey,
               let destinationKey = draft.destinationKey,
               destinationKey != sourceKey {
                dependentsBySourceKey[destinationKey, default: []].append(index)
            }
        }

        var isActive = Array(repeating: true, count: renamableDrafts.count)
        var blockedQueue: [Int] = []
        for (index, draft) in renamableDrafts.enumerated() {
            if Task.isCancelled { return [] }
            guard draft.destinationExists,
                  let sourceKey = draft.sourceKey,
                  let destinationKey = draft.destinationKey,
                  destinationKey != sourceKey else { continue }
            if activeSourceKeyCounts[destinationKey, default: 0] == 0 {
                blockedQueue.append(index)
            }
        }

        var head = 0
        while head < blockedQueue.count {
            if Task.isCancelled { return [] }
            let index = blockedQueue[head]
            head += 1
            guard isActive[index] else { continue }

            isActive[index] = false
            let draft = renamableDrafts[index]
            activeReadyIDs.remove(draft.id)

            if let sourceKey = draft.sourceKey {
                let remaining = (activeSourceKeyCounts[sourceKey] ?? 0) - 1
                activeSourceKeyCounts[sourceKey] = remaining
                if remaining <= 0, let dependents = dependentsBySourceKey[sourceKey] {
                    for dependentIndex in dependents where isActive[dependentIndex] {
                        blockedQueue.append(dependentIndex)
                    }
                }
            }
        }

        return activeReadyIDs
    }
}
