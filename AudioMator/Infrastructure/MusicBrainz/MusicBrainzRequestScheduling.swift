import Foundation

actor MusicBrainzRateLimiter {
    nonisolated static let shared = MusicBrainzRateLimiter()

    private struct Waiter {
        let id: UInt64
        var continuation: CheckedContinuation<Void, Error>?
    }

    private let minimumIntervalNanoseconds: UInt64
    private let now: @Sendable () -> UInt64
    private let sleep: @Sendable (UInt64) async -> Void
    private let grantObserver: (@Sendable (UInt64) -> Void)?
    private var waiters: [Waiter] = []
    private var drainTask: Task<Void, Never>?
    private var lastGrantUptimeNanoseconds: UInt64?
    private var reservationCount: UInt64 = 0

    init(
        minimumIntervalNanoseconds: UInt64 = 1_100_000_000,
        now: @escaping @Sendable () -> UInt64 = {
            DispatchTime.now().uptimeNanoseconds
        },
        sleep: @escaping @Sendable (UInt64) async -> Void = { nanoseconds in
            try? await Task.sleep(nanoseconds: nanoseconds)
        },
        grantObserver: (@Sendable (UInt64) -> Void)? = nil
    ) {
        self.minimumIntervalNanoseconds = minimumIntervalNanoseconds
        self.now = now
        self.sleep = sleep
        self.grantObserver = grantObserver
    }

    func waitIfNeeded() async throws {
        try Task.checkCancellation()

        let waiterID = reservationCount
        reservationCount &+= 1

        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { continuation in
                waiters.append(Waiter(id: waiterID, continuation: continuation))
                startDrainingIfNeeded()
            }
        } onCancel: {
            Task { await self.cancelWaiter(id: waiterID) }
        }
    }

    private func startDrainingIfNeeded() {
        guard drainTask == nil else { return }
        drainTask = Task { await self.drainWaiters() }
    }

    private func drainWaiters() async {
        while !waiters.isEmpty {
            await waitUntilNextGrant()
            let grantUptimeNanoseconds = now()
            lastGrantUptimeNanoseconds = grantUptimeNanoseconds
            grantObserver?(grantUptimeNanoseconds)

            let waiter = waiters.removeFirst()
            waiter.continuation?.resume()
        }

        drainTask = nil
    }

    private func waitUntilNextGrant() async {
        guard let lastGrantUptimeNanoseconds else { return }

        while true {
            let now = now()
            let (earliestGrant, overflowed) = lastGrantUptimeNanoseconds
                .addingReportingOverflow(minimumIntervalNanoseconds)
            let deadline = overflowed ? UInt64.max : earliestGrant
            guard now < deadline else { return }
            await sleep(deadline - now)
        }
    }

    private func cancelWaiter(id: UInt64) {
        guard let index = waiters.firstIndex(where: { $0.id == id }),
              let continuation = waiters[index].continuation else {
            return
        }

        // The queue entry remains as a tombstone. Removing it would collapse an
        // already-reserved slot and pull later callers forward.
        waiters[index].continuation = nil
        continuation.resume(throwing: CancellationError())
    }

    func scheduledTurnCount() -> UInt64 {
        reservationCount
    }
}

nonisolated struct MusicBrainzRetryPolicy: Sendable {
    static let production = MusicBrainzRetryPolicy(maximumRetryCount: 2, baseDelaySeconds: 2)
    static let disabled = MusicBrainzRetryPolicy(maximumRetryCount: 0, baseDelaySeconds: 0)

    let maximumRetryCount: Int
    let baseDelaySeconds: Int

    func delay(forRetry retry: Int) -> Duration {
        let exponent = min(max(0, retry), 8)
        let multiplier = 1 << exponent
        let deterministicJitterMilliseconds = 150 * (retry + 1)
        return .milliseconds(
            (max(0, baseDelaySeconds) * multiplier * 1_000) + deterministicJitterMilliseconds
        )
    }
}

actor MusicBrainzResponseCache {
    private struct Entry {
        let data: Data
        let expiresAt: Date
        var lastAccess: UInt64
    }

    private struct InFlightLoad {
        let id: UUID
        let task: Task<Void, Never>
        var waiterIDs: Set<UUID>
        var waiters: [UUID: CheckedContinuation<Data, Error>]
    }

    private let maximumEntryCount: Int
    private let maximumTotalBytes: Int
    private var entriesByURL: [URL: Entry] = [:]
    private var inFlightLoadsByURL: [URL: InFlightLoad] = [:]
    private var totalBytes = 0
    private var accessSequence: UInt64 = 0

    init(
        maximumEntryCount: Int = 128,
        maximumTotalBytes: Int = 16 * 1_024 * 1_024
    ) {
        self.maximumEntryCount = max(0, maximumEntryCount)
        self.maximumTotalBytes = max(0, maximumTotalBytes)
    }

    func data(
        for url: URL,
        timeToLive: TimeInterval,
        loader: @escaping @Sendable () async throws -> Data
    ) async throws -> Data {
        try Task.checkCancellation()

        let now = Date()
        removeExpiredEntries(at: now)
        if var entry = entriesByURL[url], entry.expiresAt > now {
            entry.lastAccess = nextAccessSequence()
            entriesByURL[url] = entry
            return entry.data
        }

        let waiterID = UUID()
        let loadID: UUID

        if var existing = inFlightLoadsByURL[url] {
            existing.waiterIDs.insert(waiterID)
            inFlightLoadsByURL[url] = existing
            loadID = existing.id
        } else {
            // Coalesce concurrent requests while at least one active waiter
            // remains; cancel the shared fetch once the last waiter leaves so
            // abandoned requests do not consume retry or rate-limit budget.
            let newLoadID = UUID()
            let expiresAt = Date().addingTimeInterval(max(0, timeToLive))
            let task = Task {
                let result: Result<Data, Error>
                do {
                    try Task.checkCancellation()
                    let data = try await loader()
                    try Task.checkCancellation()
                    result = .success(data)
                } catch {
                    result = .failure(error)
                }
                self.finishLoad(
                    id: newLoadID,
                    url: url,
                    expiresAt: expiresAt,
                    result: result
                )
            }
            inFlightLoadsByURL[url] = InFlightLoad(
                id: newLoadID,
                task: task,
                waiterIDs: [waiterID],
                waiters: [:]
            )
            loadID = newLoadID
        }

        return try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { continuation in
                attachWaiter(
                    continuation,
                    waiterID: waiterID,
                    loadID: loadID,
                    url: url
                )
            }
        } onCancel: {
            Task {
                await self.cancelWaiter(
                    waiterID: waiterID,
                    loadID: loadID,
                    url: url
                )
            }
        }
    }

    private func attachWaiter(
        _ continuation: CheckedContinuation<Data, Error>,
        waiterID: UUID,
        loadID: UUID,
        url: URL
    ) {
        if Task.isCancelled {
            continuation.resume(throwing: CancellationError())
            removeWaiterAndCancelIfLast(waiterID: waiterID, loadID: loadID, url: url)
            return
        }
        guard var load = inFlightLoadsByURL[url], load.id == loadID else {
            continuation.resume(throwing: CancellationError())
            return
        }
        load.waiters[waiterID] = continuation
        inFlightLoadsByURL[url] = load
    }

    private func cancelWaiter(
        waiterID: UUID,
        loadID: UUID,
        url: URL
    ) {
        guard var load = inFlightLoadsByURL[url], load.id == loadID else { return }
        if let continuation = load.waiters.removeValue(forKey: waiterID) {
            continuation.resume(throwing: CancellationError())
        }
        load.waiterIDs.remove(waiterID)
        if load.waiterIDs.isEmpty {
            inFlightLoadsByURL.removeValue(forKey: url)
            load.task.cancel()
        } else {
            inFlightLoadsByURL[url] = load
        }
    }

    private func removeWaiterAndCancelIfLast(
        waiterID: UUID,
        loadID: UUID,
        url: URL
    ) {
        guard var load = inFlightLoadsByURL[url], load.id == loadID else { return }
        load.waiters.removeValue(forKey: waiterID)
        load.waiterIDs.remove(waiterID)
        if load.waiterIDs.isEmpty {
            inFlightLoadsByURL.removeValue(forKey: url)
            load.task.cancel()
        } else {
            inFlightLoadsByURL[url] = load
        }
    }

    private func finishLoad(
        id loadID: UUID,
        url: URL,
        expiresAt: Date,
        result: Result<Data, Error>
    ) {
        guard let load = inFlightLoadsByURL[url], load.id == loadID else { return }
        inFlightLoadsByURL.removeValue(forKey: url)

        if case .success(let data) = result {
            insert(data, for: url, expiresAt: expiresAt)
        }
        for continuation in load.waiters.values {
            continuation.resume(with: result)
        }
    }

    func statistics() -> (entryCount: Int, totalBytes: Int) {
        (entriesByURL.count, totalBytes)
    }

    private func insert(_ data: Data, for url: URL, expiresAt: Date) {
        if let replaced = entriesByURL.removeValue(forKey: url) {
            totalBytes -= replaced.data.count
        }

        guard maximumEntryCount > 0,
              maximumTotalBytes > 0,
              data.count <= maximumTotalBytes else {
            return
        }

        entriesByURL[url] = Entry(
            data: data,
            expiresAt: expiresAt,
            lastAccess: nextAccessSequence()
        )
        totalBytes += data.count
        evictToCapacity()
    }

    private func removeExpiredEntries(at now: Date) {
        let expiredURLs = entriesByURL.compactMap { url, entry in
            entry.expiresAt <= now ? url : nil
        }
        for url in expiredURLs {
            removeEntry(for: url)
        }
    }

    private func evictToCapacity() {
        while entriesByURL.count > maximumEntryCount || totalBytes > maximumTotalBytes {
            guard let leastRecentlyUsedURL = entriesByURL.min(by: {
                $0.value.lastAccess < $1.value.lastAccess
            })?.key else {
                return
            }
            removeEntry(for: leastRecentlyUsedURL)
        }
    }

    private func removeEntry(for url: URL) {
        guard let removed = entriesByURL.removeValue(forKey: url) else { return }
        totalBytes -= removed.data.count
    }

    private func nextAccessSequence() -> UInt64 {
        accessSequence &+= 1
        return accessSequence
    }
}
