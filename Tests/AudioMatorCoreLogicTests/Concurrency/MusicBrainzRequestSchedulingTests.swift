import Foundation
import XCTest
@testable import AudioMatorCoreLogic

final class MusicBrainzRateLimiterTests: XCTestCase {
    func testConcurrentCallersReceiveGloballySpacedTurns() async throws {
        let interval: UInt64 = 35
        let clock = DeterministicRateLimitClock()
        let grants = LockedGrantRecorder()
        let limiter = MusicBrainzRateLimiter(
            minimumIntervalNanoseconds: interval,
            now: clock.now,
            sleep: clock.sleep,
            grantObserver: grants.record
        )

        try await withThrowingTaskGroup(of: Void.self) { group in
            for _ in 0..<6 {
                group.addTask {
                    try await limiter.waitIfNeeded()
                }
            }

            try await group.waitForAll()
        }

        XCTAssertEqual(grants.values, [0, 35, 70, 105, 140, 175])
    }

    func testCancellationDoesNotCollapseAlreadyReservedSchedule() async throws {
        let interval: UInt64 = 300_000_000
        let limiter = MusicBrainzRateLimiter(minimumIntervalNanoseconds: interval)

        try await limiter.waitIfNeeded()
        let cancelledWaiter = Task {
            try await limiter.waitIfNeeded()
        }
        while await limiter.scheduledTurnCount() < 2 {
            await Task.yield()
        }

        let start = DispatchTime.now().uptimeNanoseconds
        let followingWaiter = Task {
            try await limiter.waitIfNeeded()
            return DispatchTime.now().uptimeNanoseconds
        }
        cancelledWaiter.cancel()

        do {
            try await cancelledWaiter.value
            XCTFail("Expected the reserved waiter to observe cancellation")
        } catch is CancellationError {
            // Expected. Its slot deliberately remains reserved.
        }

        let followingRelease = try await followingWaiter.value
        XCTAssertGreaterThanOrEqual(followingRelease - start, 500_000_000)
    }

    func testDelayedWakeDoesNotReleaseACatchUpBurst() async throws {
        let interval: UInt64 = 30
        let clock = DeterministicRateLimitClock(firstSleepAdditionalDelay: interval * 4)
        let grants = LockedGrantRecorder()
        let limiter = MusicBrainzRateLimiter(
            minimumIntervalNanoseconds: interval,
            now: clock.now,
            sleep: clock.sleep,
            grantObserver: grants.record
        )

        try await withThrowingTaskGroup(of: Void.self) { group in
            for _ in 0..<6 {
                group.addTask {
                    try await limiter.waitIfNeeded()
                }
            }

            try await group.waitForAll()
        }

        XCTAssertEqual(grants.values, [0, 150, 180, 210, 240, 270])
    }
}

final class MusicBrainzResponseCacheTests: XCTestCase {
    func testCacheCoalescesConcurrentLoadsForTheSameURL() async throws {
        let cache = MusicBrainzResponseCache(maximumEntryCount: 10, maximumTotalBytes: 1_024)
        let loader = SuspendedLoader()
        let url = URL(string: "https://musicbrainz.org/coalesced")!
        let tasks = (0..<10).map { _ in
            Task {
                try await cache.data(for: url, timeToLive: 60) {
                    await loader.load()
                }
            }
        }

        while await loader.callCount == 0 {
            await Task.yield()
        }
        await loader.release(with: Data([1, 2, 3]))
        for task in tasks {
            let value = try await task.value
            XCTAssertEqual(value, Data([1, 2, 3]))
        }
        let callCount = await loader.callCount
        XCTAssertEqual(callCount, 1)
    }

    func testCacheEvictsLeastRecentlyUsedEntryAtCountLimit() async throws {
        let cache = MusicBrainzResponseCache(maximumEntryCount: 2, maximumTotalBytes: 1_024)
        let loads = LoadCounter()
        let firstURL = URL(string: "https://musicbrainz.org/first")!
        let secondURL = URL(string: "https://musicbrainz.org/second")!
        let thirdURL = URL(string: "https://musicbrainz.org/third")!

        _ = try await load(firstURL, cache: cache, counter: loads)
        _ = try await load(secondURL, cache: cache, counter: loads)
        _ = try await load(firstURL, cache: cache, counter: loads)
        _ = try await load(thirdURL, cache: cache, counter: loads)
        _ = try await load(secondURL, cache: cache, counter: loads)

        let counts = await loads.counts
        XCTAssertEqual(counts[firstURL], 1)
        XCTAssertEqual(counts[secondURL], 2)
        XCTAssertEqual(counts[thirdURL], 1)
        let statistics = await cache.statistics()
        XCTAssertEqual(statistics.entryCount, 2)
    }

    func testCacheEnforcesByteLimitAndSkipsOversizedResponses() async throws {
        let cache = MusicBrainzResponseCache(maximumEntryCount: 10, maximumTotalBytes: 3)
        let firstURL = URL(string: "https://musicbrainz.org/two-bytes")!
        let secondURL = URL(string: "https://musicbrainz.org/oversized")!

        _ = try await cache.data(for: firstURL, timeToLive: 60) { Data([1, 2]) }
        _ = try await cache.data(for: secondURL, timeToLive: 60) { Data([1, 2, 3, 4]) }

        let statistics = await cache.statistics()
        XCTAssertEqual(statistics.entryCount, 1)
        XCTAssertEqual(statistics.totalBytes, 2)
    }

    func testCacheCancelsSharedLoadWhenLastWaiterCancels() async throws {
        let cache = MusicBrainzResponseCache(maximumEntryCount: 10, maximumTotalBytes: 1_024)
        let loader = CancellableLoader()
        let url = URL(string: "https://musicbrainz.org/sole-waiter-cancel")!

        let soleWaiter = Task {
            try await cache.data(for: url, timeToLive: 60) {
                try await loader.load()
            }
        }

        while await loader.callCount == 0 {
            await Task.yield()
        }

        soleWaiter.cancel()

        do {
            _ = try await soleWaiter.value
            XCTFail("Expected sole waiter cancellation to throw CancellationError")
        } catch is CancellationError {
            // Expected
        }

        for _ in 0..<200 where await !loader.wasCancelled {
            try await Task.sleep(for: .milliseconds(5))
        }
        let cancelled = await loader.wasCancelled
        XCTAssertTrue(cancelled, "Cancelling the last waiter must cancel the shared in-flight load")
        let stats = await cache.statistics()
        XCTAssertEqual(stats.entryCount, 0)
    }

    func testCachePreservesCoalescingWhenSurvivingWaiterRemains() async throws {
        let cache = MusicBrainzResponseCache(maximumEntryCount: 10, maximumTotalBytes: 1_024)
        let loader = CancellableLoader()
        let url = URL(string: "https://musicbrainz.org/two-waiters")!

        let firstWaiter = Task {
            try await cache.data(for: url, timeToLive: 60) {
                try await loader.load()
            }
        }
        while await loader.callCount == 0 {
            await Task.yield()
        }

        let secondWaiter = Task {
            try await cache.data(for: url, timeToLive: 60) {
                try await loader.load()
            }
        }
        // Let secondWaiter attach to the existing in-flight load before cancelling firstWaiter.
        for _ in 0..<20 {
            await Task.yield()
        }

        firstWaiter.cancel()
        do {
            _ = try await firstWaiter.value
            XCTFail("Expected cancelled first waiter to throw CancellationError")
        } catch is CancellationError {
            // Expected
        }

        let cancelledAfterFirst = await loader.wasCancelled
        XCTAssertFalse(cancelledAfterFirst, "Shared load must stay alive while another waiter remains")

        await loader.release(with: Data([7, 8, 9]))
        let survivingValue = try await secondWaiter.value
        XCTAssertEqual(survivingValue, Data([7, 8, 9]))
        let callCount = await loader.callCount
        XCTAssertEqual(callCount, 1)
        let stats = await cache.statistics()
        XCTAssertEqual(stats.entryCount, 1)
    }

    private func load(
        _ url: URL,
        cache: MusicBrainzResponseCache,
        counter: LoadCounter
    ) async throws -> Data {
        try await cache.data(for: url, timeToLive: 60) {
            await counter.record(url)
            return Data(url.absoluteString.utf8)
        }
    }
}

private actor LoadCounter {
    private(set) var counts: [URL: Int] = [:]

    func record(_ url: URL) {
        counts[url, default: 0] += 1
    }
}

private actor SuspendedLoader {
    private(set) var callCount = 0
    private var continuation: CheckedContinuation<Data, Never>?

    func load() async -> Data {
        callCount += 1
        return await withCheckedContinuation { continuation in
            self.continuation = continuation
        }
    }

    func release(with data: Data) {
        continuation?.resume(returning: data)
        continuation = nil
    }
}

private actor CancellableLoader {
    private(set) var callCount = 0
    private(set) var wasCancelled = false
    private var continuation: CheckedContinuation<Data, Error>?

    func load() async throws -> Data {
        callCount += 1
        return try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { continuation in
                if Task.isCancelled {
                    wasCancelled = true
                    continuation.resume(throwing: CancellationError())
                } else {
                    self.continuation = continuation
                }
            }
        } onCancel: {
            Task { await self.markCancelled() }
        }
    }

    private func markCancelled() {
        wasCancelled = true
        continuation?.resume(throwing: CancellationError())
        continuation = nil
    }

    func release(with data: Data) {
        continuation?.resume(returning: data)
        continuation = nil
    }
}

private final class DeterministicRateLimitClock: @unchecked Sendable {
    private let lock = NSLock()
    private var uptimeNanoseconds: UInt64 = 0
    private var firstSleepAdditionalDelay: UInt64?

    init(firstSleepAdditionalDelay: UInt64? = nil) {
        self.firstSleepAdditionalDelay = firstSleepAdditionalDelay
    }

    func now() -> UInt64 {
        lock.lock()
        defer { lock.unlock() }
        return uptimeNanoseconds
    }

    func sleep(requestedNanoseconds: UInt64) async {
        advance(by: requestedNanoseconds)
        await Task.yield()
    }

    private func advance(by requestedNanoseconds: UInt64) {
        lock.lock()
        let additionalDelay = firstSleepAdditionalDelay ?? 0
        firstSleepAdditionalDelay = nil
        uptimeNanoseconds &+= requestedNanoseconds
        uptimeNanoseconds &+= additionalDelay
        lock.unlock()
    }
}

private final class LockedGrantRecorder: @unchecked Sendable {
    private let lock = NSLock()
    private var recordedValues: [UInt64] = []

    var values: [UInt64] {
        lock.lock()
        defer { lock.unlock() }
        return recordedValues
    }

    func record(_ value: UInt64) {
        lock.lock()
        recordedValues.append(value)
        lock.unlock()
    }
}
