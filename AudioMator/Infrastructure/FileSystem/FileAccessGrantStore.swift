import Foundation

/// Persistent security-scoped bookmarks for folders the user permitted for
/// file access. Storage, bookmark refresh and corrupt-collection handling are
/// shared with `WatchedFolderStore` through `BookmarkCollectionPersistence`.
final class FileAccessGrantStore {
    private var persistence: BookmarkCollectionPersistence<FileAccessGrantRecord>

    var loadState: BookmarkCollectionLoadState { persistence.loadState }
    var unresolvedRecordCount: Int { persistence.unresolvedRecordCount }
    var unresolvedBookmarks: [UnresolvedBookmark] { persistence.unresolvedBookmarks }
    var unresolvedDisplayNames: [String] { unresolvedBookmarks.map(\.displayName) }

    init(
        userDefaults: UserDefaults = .standard,
        securityScopePolicy: BookmarkSecurityScopePolicy = .runtimeDefault,
        bookmarkCoder: BookmarkCoder = .live
    ) {
        persistence = BookmarkCollectionPersistence(
            userDefaults: userDefaults,
            storageKey: "fileAccessGrantRecords",
            corruptBackupKey: "fileAccessGrantRecords.corruptBackup",
            securityScopePolicy: securityScopePolicy,
            bookmarkCoder: bookmarkCoder,
            recordDisplayName: { $0.displayName },
            recordBookmarkData: { $0.bookmarkData },
            recordPath: { $0.lastKnownPath },
            makeRecord: { FileAccessGrantRecord(id: $0, displayName: $1, bookmarkData: $2, lastKnownPath: $3) }
        )
    }

    func loadGrants() -> [FileAccessGrant] {
        persistence.load().map {
            FileAccessGrant(
                id: $0.id,
                displayName: $0.displayName,
                url: $0.url,
                bookmarkData: $0.bookmarkData
            )
        }
    }

    @discardableResult
    func saveGrants(
        _ grants: [FileAccessGrant],
        reauthorizing ids: Set<UUID> = [],
        forgetting forgottenID: UUID? = nil
    ) -> Bool {
        persistence.save(
            grants.map {
                FileAccessGrantRecord(
                    id: $0.id,
                    displayName: $0.displayName,
                    bookmarkData: $0.bookmarkData,
                    lastKnownPath: $0.url.standardizedFileURL.path
                )
            },
            reauthorizing: ids,
            forgetting: forgottenID
        )
    }

    func makeGrant(from url: URL) throws -> FileAccessGrant {
        let normalizedURL = url.standardizedFileURL
        return FileAccessGrant(
            id: UUID(),
            displayName: FileManager.default.displayName(atPath: normalizedURL.path),
            url: normalizedURL,
            bookmarkData: try persistence.makeBookmarkData(for: normalizedURL)
        )
    }
}
