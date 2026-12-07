import Foundation

/// Serializes mutations that touch the same normalized file URL.
///
/// A mutation may reserve more than one URL so multi-file operations such as a
/// rename transaction cannot overlap metadata writes to either the source or
/// destination path. Reservations are acquired atomically to avoid deadlocks.
actor FileMutationCoordinator {
    // The lock protects the termination gate so AppKit termination checks can
    // reserve an idle coordinator synchronously without hopping onto DispatchQueue.main.
    private nonisolated final class TerminationGate: @unchecked Sendable {
        private let lock = NSLock()
        private var activeOperations = 0
        private var isTerminating = false

        func beginOperation() -> Bool {
            lock.withLock {
                guard !isTerminating else { return false }
                activeOperations += 1
                return true
            }
        }

        func endOperation() {
            lock.withLock {
                activeOperations -= 1
            }
        }

        func beginTerminationIfIdle() -> Bool {
            lock.withLock {
                guard !isTerminating, activeOperations == 0 else {
                    return false
                }
                isTerminating = true
                return true
            }
        }

        func cancelTermination() {
            lock.withLock {
                isTerminating = false
            }
        }
    }

    private struct Waiter {
        let id: UUID
        let keys: Set<String>
        let continuation: CheckedContinuation<Void, Error>
    }

    private var reservedKeys: Set<String> = []
    private var waiters: [Waiter] = []
    private var pendingWaiterIDs: Set<UUID> = []
    private var cancelledWaiterIDs: Set<UUID> = []
    private let terminationGate = TerminationGate()

    var queuedMutationCount: Int {
        pendingWaiterIDs.count
    }

    /// Reserves the idle coordinator synchronously so a new write cannot race an approved quit.
    nonisolated func beginTerminationIfIdle() -> Bool {
        terminationGate.beginTerminationIfIdle()
    }

    nonisolated func cancelTermination() {
        terminationGate.cancelTermination()
    }

    func withExclusiveAccess<Value: Sendable>(
        to urls: [URL],
        perform operation: @Sendable () async throws -> Value
    ) async throws -> Value {
        guard terminationGate.beginOperation() else { throw CancellationError() }
        defer { terminationGate.endOperation() }
        let keys = Self.reservationKeys(for: urls)
        try await acquire(keys)
        defer { release(keys) }
        try Task.checkCancellation()
        return try await operation()
    }

    nonisolated private static func reservationKeys(for urls: [URL]) -> Set<String> {
        var keys: Set<String> = []
        for url in urls {
            keys.formUnion(FileSystemPathSemantics.reservationKeys(for: url))
        }
        return keys
    }

    private func acquire(_ keys: Set<String>) async throws {
        guard !keys.isEmpty else { return }
        try Task.checkCancellation()

        if reservedKeys.isDisjoint(with: keys),
           waiters.allSatisfy({ $0.keys.isDisjoint(with: keys) }) {
            reservedKeys.formUnion(keys)
            return
        }

        let waiterID = UUID()
        pendingWaiterIDs.insert(waiterID)

        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { continuation in
                enqueueWaiter(
                    Waiter(id: waiterID, keys: keys, continuation: continuation)
                )
            }
        } onCancel: {
            Task {
                await self.cancelWaiter(id: waiterID)
            }
        }
    }

    private func enqueueWaiter(_ waiter: Waiter) {
        if cancelledWaiterIDs.remove(waiter.id) != nil {
            pendingWaiterIDs.remove(waiter.id)
            waiter.continuation.resume(throwing: CancellationError())
            return
        }

        if reservedKeys.isDisjoint(with: waiter.keys),
           waiters.allSatisfy({ $0.keys.isDisjoint(with: waiter.keys) }) {
            pendingWaiterIDs.remove(waiter.id)
            reservedKeys.formUnion(waiter.keys)
            waiter.continuation.resume()
            return
        }

        waiters.append(waiter)
    }

    private func cancelWaiter(id: UUID) {
        guard pendingWaiterIDs.contains(id) else { return }

        if let index = waiters.firstIndex(where: { $0.id == id }) {
            let waiter = waiters.remove(at: index)
            pendingWaiterIDs.remove(id)
            waiter.continuation.resume(throwing: CancellationError())
            scheduleEligibleWaiters()
        } else {
            cancelledWaiterIDs.insert(id)
        }
    }

    private func release(_ keys: Set<String>) {
        guard !keys.isEmpty else { return }
        reservedKeys.subtract(keys)

        scheduleEligibleWaiters()
    }

    /// Grants a later waiter only when it conflicts with neither active work nor
    /// any older waiter that is still blocked. This preserves useful concurrency
    /// without allowing a broad, older reservation to starve under new traffic.
    private func scheduleEligibleWaiters() {
        var index = 0
        var earlierWaitingKeys: Set<String> = []
        while index < waiters.count {
            let waiter = waiters[index]
            guard reservedKeys.isDisjoint(with: waiter.keys),
                  earlierWaitingKeys.isDisjoint(with: waiter.keys) else {
                earlierWaitingKeys.formUnion(waiter.keys)
                index += 1
                continue
            }

            waiters.remove(at: index)
            pendingWaiterIDs.remove(waiter.id)
            reservedKeys.formUnion(waiter.keys)
            waiter.continuation.resume()
        }
    }
}
