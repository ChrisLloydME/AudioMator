import Foundation

/// Persistent security-scoped bookmarks for the user's watched folders.
/// Storage, bookmark refresh and corrupt-collection handling are shared with
/// `FileAccessGrantStore` through `BookmarkCollectionPersistence`.
final class WatchedFolderStore {
    private var persistence: BookmarkCollectionPersistence<WatchedFolderRecord>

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
            storageKey: "watchedFolderRecords",
            corruptBackupKey: "watchedFolderRecords.corruptBackup",
            securityScopePolicy: securityScopePolicy,
            bookmarkCoder: bookmarkCoder,
            recordDisplayName: { $0.displayName },
            recordBookmarkData: { $0.bookmarkData },
            recordPath: { $0.lastKnownPath },
            makeRecord: { WatchedFolderRecord(id: $0, displayName: $1, bookmarkData: $2, lastKnownPath: $3) }
        )
    }

    func loadFolders() -> [WatchedFolder] {
        persistence.load().map {
            WatchedFolder(
                id: $0.id,
                displayName: $0.displayName,
                url: $0.url,
                bookmarkData: $0.bookmarkData
            )
        }
    }

    @discardableResult
    func saveFolders(
        _ folders: [WatchedFolder],
        reauthorizing ids: Set<UUID> = [],
        forgetting forgottenID: UUID? = nil
    ) -> Bool {
        persistence.save(
            folders.map {
                WatchedFolderRecord(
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

    func makeFolder(from url: URL) throws -> WatchedFolder {
        let normalizedURL = url.standardizedFileURL
        return WatchedFolder(
            id: UUID(),
            displayName: FileManager.default.displayName(atPath: normalizedURL.path),
            url: normalizedURL,
            bookmarkData: try persistence.makeBookmarkData(for: normalizedURL)
        )
    }
}
