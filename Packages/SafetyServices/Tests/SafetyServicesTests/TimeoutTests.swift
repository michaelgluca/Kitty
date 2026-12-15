import Foundation
import Testing

@testable import SafetyServices

/// An operation that ignores cancellation and does not finish until opened — the
/// worst-behaved location provider imaginable.
private final class Gate: @unchecked Sendable {
    private let lock = NSLock()
    private var isOpen = false
    private var waiters: [CheckedContinuation<Void, Never>] = []

    func wait() async {
        await withCheckedContinuation { continuation in
            let resumeNow = lock.withLock { () -> Bool in
                if isOpen { return true }
                waiters.append(continuation)
                return false
            }
            if resumeNow { continuation.resume() }
        }
    }

    func open() {
        let pending = lock.withLock { () -> [CheckedContinuation<Void, Never>] in
            isOpen = true
            defer { waiters = [] }
            return waiters
        }
        pending.forEach { $0.resume() }
    }
}

private final class Flag: @unchecked Sendable {
    private let lock = NSLock()
    private var value = false
    func set() { lock.withLock { value = true } }
    var isSet: Bool { lock.withLock { value } }
}

@Suite("First result within a timeout")
struct TimeoutTests {

    @Test("Returns the value when the operation answers in time")
    func answersInTime() async {
        let result: Int? = await firstResult(within: .seconds(5)) { 42 }
        #expect(result == 42)
    }

    @Test("Returns nil when the operation answers nil")
    func answersNil() async {
        let result: Int? = await firstResult(within: .seconds(5)) { nil }
        #expect(result == nil)
    }

    // A regression here would hang rather than fail, so it is given a time limit.
    @Test("Gives up on time even when the operation ignores cancellation", .timeLimit(.minutes(1)))
    func abandonsAHungOperation() async {
        let gate = Gate()
        let clock = ContinuousClock()
        let start = clock.now
        let result: Int? = await firstResult(within: .milliseconds(100)) {
            await gate.wait()
            return 1
        }
        #expect(result == nil)
        // Generous, because CI machines are slow. A hang would be forever.
        #expect(clock.now - start < .seconds(3))
        gate.open()
    }

    @Test("Cancels the abandoned operation, so one that listens can stop early")
    func cancelsTheLoser() async throws {
        let cancelled = Flag()
        let _: Int? = await firstResult(within: .milliseconds(50)) {
            do {
                try await Task.sleep(for: .seconds(30))
            } catch {
                cancelled.set()
            }
            return nil
        }
        for _ in 0..<100 where !cancelled.isSet {
            try await Task.sleep(for: .milliseconds(20))
        }
        #expect(cancelled.isSet)
    }

    @Test("Cancelling the caller cancels the operation, and the caller still gets its answer", .timeLimit(.minutes(1)))
    func callerCancellationReachesTheOperation() async {
        let cancelled = Flag()
        let started = Gate()
        let caller = Task { () -> Int? in
            await firstResult(within: .seconds(30)) {
                started.open()
                do {
                    try await Task.sleep(for: .seconds(30))
                } catch {
                    cancelled.set()
                }
                return 7
            }
        }
        await started.wait()
        caller.cancel()
        // The operation heard the cancellation and answered at once, well inside
        // the thirty seconds either sleep would otherwise take.
        #expect(await caller.value == 7)
        #expect(cancelled.isSet)
    }

    @Test("An operation that ignores a cancelled caller is still bounded by the timeout", .timeLimit(.minutes(1)))
    func cancelledCallerStillTimesOut() async {
        let gate = Gate()
        let started = Gate()
        let caller = Task { () -> Int? in
            await firstResult(within: .milliseconds(100)) {
                started.open()
                await gate.wait()
                return 1
            }
        }
        await started.wait()
        caller.cancel()
        #expect(await caller.value == nil)
        gate.open()
    }
}
