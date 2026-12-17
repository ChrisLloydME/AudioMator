import XCTest
@testable import AudioMator

#if os(macOS)
nonisolated final class ProviderSearchRestartTests: XCTestCase {
    @MainActor
    func testMusicBrainzSeededModeNotificationDoesNotCancelInitialSearch() {
        let gate = NonCooperativeProviderSearchGate()
        let store = MusicBrainzBrowserStore(
            client: NonCooperativeMusicBrainzBrowserClient(gate: gate)
        )
        store.apply(seed: MusicBrainzSearchSeed(
            mode: .file,
            title: "Track",
            artist: "Artist",
            albumArtist: "Artist",
            album: "Album",
            trackNumber: "1",
            trackTotal: 1,
            durationMilliseconds: 180_000,
            releaseDate: "",
            isrc: "",
            barcode: "",
            musicBrainzAlbumID: "",
            musicBrainzTrackID: "",
            fileInputs: [],
            link: "",
            sourceDescription: "Test selection"
        ))

        store.search()
        store.handleModeChange(from: .track, to: .file)

        XCTAssertTrue(
            store.isSearching,
            "The deferred mode notification from seeding must not cancel the initial search."
        )
        store.closeWindowSession()
    }

    @MainActor
    func testiTunesAlbumMatchingDoesNotBlockMainActor() async throws {
        let matchingGate = BlockingSynchronousGate()
        let detail = makeAlbumDetail()
        let store = iTunesBrowserStore(
            client: ImmediateiTunesDetailClient(detail: detail),
            albumMatcher: { selection, _ in
                matchingGate.blockUntilReleased()
                return iTunesAlbumMatchPreview(
                    totalSelectedFiles: selection.files.count,
                    matchedAssignments: [],
                    unmatchedFiles: selection.files,
                    unassignedTracks: [],
                    overallScore: 0
                )
            }
        )
        store.seed(from: [
            AudioFileTestFactory.make(title: "Track", artist: "Artist", album: "Album")
        ])

        let context = iTunesSearchContext(
            storefront: store.storefront,
            generation: UUID(),
            submittedSelection: store.fileSelectionSummary
        )
        let detailTask = Task {
            try await store.albumDetail(for: detail.album, context: context)
        }
        let matcherStarted = try await waitUntil { matchingGate.didStart }

        XCTAssertTrue(matcherStarted)
        XCTAssertTrue(
            Thread.isMainThread,
            "The test must resume on the main actor while the matcher is still blocked off-main."
        )

        matchingGate.release()
        let resolved = try await detailTask.value
        XCTAssertEqual(resolved.selectionMatchPreview?.totalSelectedFiles, 1)
    }

    @MainActor
    func testiTunesCancelledNonCooperativeSearchReleasesStoreAndLoadingState() async throws {
        let gate = NonCooperativeProviderSearchGate()
        defer { Task { await gate.finish() } }
        var store: iTunesBrowserStore? = iTunesBrowserStore(
            client: NonCooperativeiTunesBrowserClient(gate: gate)
        )
        let weakStore = WeakReference(store)
        store?.titleQuery = "Never Finishes"

        store?.search()
        try await gate.waitUntilStarted()
        store?.closeWindowSession()
        XCTAssertFalse(store?.isSearching ?? true)
        store = nil
        await drainCancelledSearchCompletion()

        XCTAssertNil(
            weakStore.value,
            "A non-cooperative provider request must not retain its browser store after closure."
        )
        await gate.finish()
    }

    @MainActor
    func testiTunesNonCooperativeSearchReachesTimeoutState() async throws {
        let gate = NonCooperativeProviderSearchGate()
        defer { Task { await gate.finish() } }
        let store = iTunesBrowserStore(
            client: NonCooperativeiTunesBrowserClient(gate: gate),
            operationTimeout: .milliseconds(30)
        )
        store.titleQuery = "Never Finishes"

        store.search()
        try await gate.waitUntilStarted()
        let didFinish = try await waitUntil { !store.isSearching }

        XCTAssertTrue(didFinish)
        XCTAssertEqual(store.errorMessage, "Searching iTunes took too long to complete.")
        await gate.finish()
    }

    @MainActor
    func testMusicBrainzCancelledNonCooperativeSearchReleasesStoreAndLoadingState() async throws {
        let gate = NonCooperativeProviderSearchGate()
        defer { Task { await gate.finish() } }
        var store: MusicBrainzBrowserStore? = MusicBrainzBrowserStore(
            client: NonCooperativeMusicBrainzBrowserClient(gate: gate)
        )
        let weakStore = WeakReference(store)
        store?.titleQuery = "Never Finishes"

        store?.search()
        try await gate.waitUntilStarted()
        store?.closeWindowSession()
        XCTAssertFalse(store?.isSearching ?? true)
        store = nil
        await drainCancelledSearchCompletion()

        XCTAssertNil(
            weakStore.value,
            "A non-cooperative provider request must not retain its browser store after closure."
        )
        await gate.finish()
    }

    @MainActor
    func testMusicBrainzNonCooperativeSearchReachesTimeoutState() async throws {
        let gate = NonCooperativeProviderSearchGate()
        defer { Task { await gate.finish() } }
        let store = MusicBrainzBrowserStore(
            client: NonCooperativeMusicBrainzBrowserClient(gate: gate),
            operationTimeout: .milliseconds(30)
        )
        store.titleQuery = "Never Finishes"

        store.search()
        try await gate.waitUntilStarted()
        let didFinish = try await waitUntil { !store.isSearching }

        XCTAssertTrue(didFinish)
        XCTAssertEqual(store.errorMessage, "Searching MusicBrainz took too long to complete.")
        await gate.finish()
    }

    @MainActor
    func testMusicBrainzPreloadReturnsAfterNonCooperativeDetailTimeout() async throws {
        let gate = NonCooperativeProviderSearchGate()
        defer { Task { await gate.finish() } }
        let store = MusicBrainzBrowserStore(
            client: NonCooperativeMusicBrainzBrowserClient(gate: gate),
            detailTimeout: .milliseconds(30),
            preloadTimeBudget: .milliseconds(100)
        )
        let release = makeMusicBrainzRelease(recordingID: "recording-id")
        var lastProgress = (completed: 0, total: 0)

        let preloadTask = Task {
            await store.preloadRecordingDetails(for: release) { completed, total in
                lastProgress = (completed, total)
            }
        }
        defer { preloadTask.cancel() }
        try await gate.waitUntilStarted()
        let didReturn = try await waitUntil { preloadTask.isCancelled || lastProgress.completed == 1 }

        XCTAssertTrue(didReturn)
        XCTAssertEqual(lastProgress.completed, 1)
        XCTAssertEqual(lastProgress.total, 1)
        await preloadTask.value
        await gate.finish()
    }

    @MainActor
    func testCancelledMusicBrainzPreloadDoesNotPublishProgressAfterCancellation() async throws {
        let gate = NonCooperativeProviderSearchGate()
        defer { Task { await gate.finish() } }
        let store = MusicBrainzBrowserStore(
            client: NonCooperativeMusicBrainzBrowserClient(gate: gate),
            detailTimeout: .seconds(30),
            preloadTimeBudget: .seconds(30)
        )
        let release = makeMusicBrainzRelease(recordingID: "recording-id")
        var progressUpdates: [(completed: Int, total: Int)] = []

        let preloadTask = Task {
            await store.preloadRecordingDetails(for: release) { completed, total in
                progressUpdates.append((completed, total))
            }
        }
        defer { preloadTask.cancel() }
        try await gate.waitUntilStarted()
        preloadTask.cancel()
        await preloadTask.value

        XCTAssertEqual(progressUpdates.count, 1)
        XCTAssertEqual(progressUpdates.first?.completed, 0)
        XCTAssertEqual(progressUpdates.first?.total, 1)
        await gate.finish()
    }

    @MainActor
    func testiTunesRestartedSearchIgnoresCancellationCompletionFromPreviousRequest() async throws {
        let gate = RestartableProviderSearchGate()
        defer { Task { await gate.releaseSecondCall() } }
        let store = iTunesBrowserStore(client: RestartableiTunesBrowserClient(gate: gate))
        store.titleQuery = "Restarted Search"

        store.search()
        try await gate.waitUntilCallCount(1)
        store.search()
        try await gate.waitUntilCallCount(2)
        try await gate.waitUntilCancellationCount(1)
        await drainCancelledSearchCompletion()

        XCTAssertTrue(
            store.isSearching,
            "A cancelled iTunes request must not finish its replacement search."
        )

        await gate.releaseSecondCall()
        try await waitUntilSearchFinishes { store.isSearching }
        XCTAssertFalse(store.isSearching)
        XCTAssertNil(store.errorMessage)
    }

    @MainActor
    func testMusicBrainzRestartedSearchIgnoresCancellationCompletionFromPreviousRequest() async throws {
        let gate = RestartableProviderSearchGate()
        defer { Task { await gate.releaseSecondCall() } }
        let store = MusicBrainzBrowserStore(client: RestartableMusicBrainzBrowserClient(gate: gate))
        store.titleQuery = "Restarted Search"

        store.search()
        try await gate.waitUntilCallCount(1)
        store.search()
        try await gate.waitUntilCallCount(2)
        try await gate.waitUntilCancellationCount(1)
        await drainCancelledSearchCompletion()

        XCTAssertTrue(
            store.isSearching,
            "A cancelled MusicBrainz request must not finish its replacement search."
        )

        await gate.releaseSecondCall()
        try await waitUntilSearchFinishes { store.isSearching }
        XCTAssertFalse(store.isSearching)
        XCTAssertNil(store.errorMessage)
    }

    private func waitUntilSearchFinishes(
        _ isSearching: () -> Bool,
        file: StaticString = #filePath,
        line: UInt = #line
    ) async throws {
        let clock = ContinuousClock()
        let deadline = clock.now.advanced(by: .seconds(2))
        while isSearching(), clock.now < deadline {
            try await Task.sleep(for: .milliseconds(10))
        }
        XCTAssertFalse(isSearching(), "Timed out waiting for provider search", file: file, line: line)
    }

    private func drainCancelledSearchCompletion() async {
        for _ in 0..<10 {
            await Task.yield()
        }
    }

    private func waitUntil(
        timeout: Duration = .seconds(2),
        _ condition: () -> Bool
    ) async throws -> Bool {
        let clock = ContinuousClock()
        let deadline = clock.now.advanced(by: timeout)
        while clock.now < deadline {
            if condition() { return true }
            try await Task.sleep(for: .milliseconds(10))
        }
        return condition()
    }

    private func makeAlbumDetail() -> iTunesAlbumDetail {
        iTunesAlbumDetail(
            album: iTunesAlbumResult(
                collectionID: 42,
                artistID: nil,
                collectionArtistID: nil,
                collectionName: "Album",
                artistName: "Artist",
                collectionArtistName: "Artist",
                trackCount: 0,
                releaseDate: "",
                primaryGenreName: "",
                country: "US",
                copyright: "",
                contentAdvisoryRating: "",
                collectionExplicitness: "",
                collectionViewURL: nil,
                artistViewURL: nil,
                selectionMatchPreview: nil,
                selectionMatchScore: nil
            ),
            tracks: [],
            selectionMatchPreview: nil
        )
    }

    @MainActor
    private func makeMusicBrainzRelease(recordingID: String) -> MusicBrainzReleaseDetail {
        MusicBrainzReleaseDetail(
            id: "release-id",
            title: "Album",
            artistCredit: "Artist",
            date: "",
            country: "US",
            status: "Official",
            barcode: "",
            packaging: "",
            asin: "",
            quality: "",
            language: "",
            script: "",
            annotation: "",
            genres: [],
            tags: [],
            releaseGroupTitle: "Album",
            releaseGroupID: "release-group-id",
            releaseGroupPrimaryType: "Album",
            releaseGroupSecondaryTypes: [],
            labels: [],
            media: [
                MusicBrainzReleaseDetail.Medium(
                    id: "medium-id",
                    title: "",
                    format: "Digital Media",
                    trackCount: 1,
                    discIDs: [],
                    tracks: [
                        MusicBrainzReleaseDetail.Medium.Track(
                            id: "track-id",
                            number: "1",
                            title: "Track",
                            artistCredit: "Artist",
                            durationMilliseconds: nil,
                            recordingID: recordingID,
                            isrcs: []
                        )
                    ]
                )
            ],
            selectionMatchPreview: nil
        )
    }
}

private nonisolated final class BlockingSynchronousGate: @unchecked Sendable {
    private let lock = NSLock()
    private let releaseSemaphore = DispatchSemaphore(value: 0)
    private var started = false

    var didStart: Bool {
        lock.withLock { started }
    }

    func blockUntilReleased() {
        lock.withLock { started = true }
        releaseSemaphore.wait()
    }

    func release() {
        releaseSemaphore.signal()
    }
}

private nonisolated final class WeakReference<Value: AnyObject>: @unchecked Sendable {
    weak var value: Value?

    init(_ value: Value?) {
        self.value = value
    }
}

private actor NonCooperativeProviderSearchGate {
    private var continuation: CheckedContinuation<Void, Never>?
    private var started = false
    private var finished = false

    func suspendIgnoringCancellation() async {
        started = true
        guard !finished else { return }
        await withCheckedContinuation { continuation in
            if finished {
                continuation.resume()
            } else {
                self.continuation = continuation
            }
        }
    }

    func waitUntilStarted(
        timeout: Duration = .seconds(5),
        file: StaticString = #filePath,
        line: UInt = #line
    ) async throws {
        let deadline = ContinuousClock.now.advanced(by: timeout)
        while !started, ContinuousClock.now < deadline {
            try await Task.sleep(for: .milliseconds(5))
        }
        guard started else {
            let message = "Timed out waiting for non-cooperative provider search to start"
            XCTFail(message, file: file, line: line)
            throw NSError(
                domain: "ProviderSearchRestartTests",
                code: 1,
                userInfo: [NSLocalizedDescriptionKey: message]
            )
        }
    }

    func finish() {
        finished = true
        continuation?.resume()
        continuation = nil
    }
}

private struct ImmediateiTunesDetailClient: iTunesBrowserClient {
    let detail: iTunesAlbumDetail

    func search(matching query: iTunesSearchQuery, limit: Int) async throws -> iTunesSearchResults {
        .tracks([])
    }

    func albumDetail(collectionID: Int, country: String, language: iTunesCatalogLanguage?) async throws -> iTunesAlbumDetail {
        detail
    }
}

private struct NonCooperativeiTunesBrowserClient: iTunesBrowserClient {
    let gate: NonCooperativeProviderSearchGate

    func search(matching query: iTunesSearchQuery, limit: Int) async throws -> iTunesSearchResults {
        await gate.suspendIgnoringCancellation()
        return .tracks([])
    }

    func albumDetail(collectionID: Int, country: String, language: iTunesCatalogLanguage?) async throws -> iTunesAlbumDetail {
        throw ProviderSearchTestError.unexpectedDetailRequest
    }
}

private struct NonCooperativeMusicBrainzBrowserClient: MusicBrainzBrowserClient {
    let gate: NonCooperativeProviderSearchGate

    func search(matching query: MusicBrainzSearchQuery, limit: Int) async throws -> MusicBrainzSearchResults {
        await gate.suspendIgnoringCancellation()
        return .recordings([])
    }

    func recordingDetail(
        id: String,
        fallbackReleases: [MusicBrainzRecordingResult.Release]
    ) async throws -> MusicBrainzRecordingDetail {
        await gate.suspendIgnoringCancellation()
        throw ProviderSearchTestError.unexpectedDetailRequest
    }

    func releaseDetail(id: String) async throws -> MusicBrainzReleaseDetail {
        throw ProviderSearchTestError.unexpectedDetailRequest
    }
}

private actor RestartableProviderSearchGate {
    private var callCount = 0
    private var cancellationCount = 0
    private var callCountWaiters: [(Int, CheckedContinuation<Void, Never>)] = []
    private var cancellationWaiters: [(Int, CheckedContinuation<Void, Never>)] = []
    private var secondCallContinuation: CheckedContinuation<Void, Never>?
    private var isSecondCallReleased = false

    func beginCall() -> Int {
        callCount += 1
        resumeSatisfiedWaiters(currentCount: callCount, waiters: &callCountWaiters)
        return callCount
    }

    func recordCancellation() {
        cancellationCount += 1
        resumeSatisfiedWaiters(currentCount: cancellationCount, waiters: &cancellationWaiters)
    }

    func waitUntilCallCount(
        _ expectedCount: Int,
        timeout: Duration = .seconds(5),
        file: StaticString = #filePath,
        line: UInt = #line
    ) async throws {
        let deadline = ContinuousClock.now.advanced(by: timeout)
        while callCount < expectedCount, ContinuousClock.now < deadline {
            try await Task.sleep(for: .milliseconds(5))
        }
        guard callCount >= expectedCount else {
            let message = "Timed out waiting for provider call count \(expectedCount) (observed \(callCount))"
            XCTFail(message, file: file, line: line)
            throw NSError(
                domain: "ProviderSearchRestartTests",
                code: 2,
                userInfo: [NSLocalizedDescriptionKey: message]
            )
        }
    }

    func waitUntilCancellationCount(
        _ expectedCount: Int,
        timeout: Duration = .seconds(5),
        file: StaticString = #filePath,
        line: UInt = #line
    ) async throws {
        let deadline = ContinuousClock.now.advanced(by: timeout)
        while cancellationCount < expectedCount, ContinuousClock.now < deadline {
            try await Task.sleep(for: .milliseconds(5))
        }
        guard cancellationCount >= expectedCount else {
            let message = "Timed out waiting for provider cancellation count \(expectedCount) (observed \(cancellationCount))"
            XCTFail(message, file: file, line: line)
            throw NSError(
                domain: "ProviderSearchRestartTests",
                code: 3,
                userInfo: [NSLocalizedDescriptionKey: message]
            )
        }
    }

    func waitForSecondCallRelease() async {
        guard !isSecondCallReleased else { return }
        await withCheckedContinuation { secondCallContinuation = $0 }
    }

    func releaseSecondCall() {
        isSecondCallReleased = true
        secondCallContinuation?.resume()
        secondCallContinuation = nil
    }

    private func resumeSatisfiedWaiters(
        currentCount: Int,
        waiters: inout [(Int, CheckedContinuation<Void, Never>)]
    ) {
        let satisfied = waiters.filter { currentCount >= $0.0 }
        waiters.removeAll { currentCount >= $0.0 }
        satisfied.forEach { $0.1.resume() }
    }
}

private enum ProviderSearchTestError: Error {
    case unexpectedDetailRequest
}

private final class RestartableiTunesBrowserClient: iTunesBrowserClient, @unchecked Sendable {
    private let gate: RestartableProviderSearchGate

    init(gate: RestartableProviderSearchGate) {
        self.gate = gate
    }

    func search(matching query: iTunesSearchQuery, limit: Int) async throws -> iTunesSearchResults {
        let callIndex = await gate.beginCall()
        if callIndex == 1 {
            do {
                try await Task.sleep(for: .seconds(60))
            } catch {
                await gate.recordCancellation()
                throw error
            }
        } else {
            await gate.waitForSecondCallRelease()
        }
        return .tracks([])
    }

    func albumDetail(collectionID: Int, country: String, language: iTunesCatalogLanguage?) async throws -> iTunesAlbumDetail {
        throw ProviderSearchTestError.unexpectedDetailRequest
    }
}

private final class RestartableMusicBrainzBrowserClient: MusicBrainzBrowserClient, @unchecked Sendable {
    private let gate: RestartableProviderSearchGate

    init(gate: RestartableProviderSearchGate) {
        self.gate = gate
    }

    func search(matching query: MusicBrainzSearchQuery, limit: Int) async throws -> MusicBrainzSearchResults {
        let callIndex = await gate.beginCall()
        if callIndex == 1 {
            do {
                try await Task.sleep(for: .seconds(60))
            } catch {
                await gate.recordCancellation()
                throw error
            }
        } else {
            await gate.waitForSecondCallRelease()
        }
        return .recordings([])
    }

    func recordingDetail(
        id: String,
        fallbackReleases: [MusicBrainzRecordingResult.Release]
    ) async throws -> MusicBrainzRecordingDetail {
        throw ProviderSearchTestError.unexpectedDetailRequest
    }

    func releaseDetail(id: String) async throws -> MusicBrainzReleaseDetail {
        throw ProviderSearchTestError.unexpectedDetailRequest
    }
}
#endif
