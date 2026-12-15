import Foundation

/// Runs `operation` and returns its result, or `nil` once `timeout` has passed —
/// whichever comes first.
///
/// It does not wait for `operation` to acknowledge cancellation. A task group would:
/// a group cannot return until every child has finished, so a location stream that
/// ignored cancellation would hold the alert hostage. Here the loser is cancelled and
/// abandoned, and the caller carries on. This is what makes "the alert never blocks
/// on location" true however a provider behaves.
///
/// When the operation answers first, the timer is cancelled so it does not sit
/// asleep for the rest of the timeout. When the caller is cancelled, the operation
/// is cancelled too, so one that listens can stop early; the answer still arrives
/// through the same two routes, so the caller is never left waiting.
public func firstResult<T: Sendable>(
    within timeout: Duration,
    _ operation: @escaping @Sendable () async -> T?
) async -> T? {
    let race = Race<T>()
    return await withTaskCancellationHandler {
        await withCheckedContinuation { continuation in
            race.begin(continuation)
            let work = Task { race.finish(await operation()) }
            let timer = Task {
                do {
                    try await Task.sleep(for: timeout)
                } catch {
                    // Only cancellation ends the sleep early, and the timer is
                    // cancelled only once the race already has its answer.
                    return
                }
                work.cancel()
                race.finish(nil)
            }
            race.started(work: work, timer: timer)
        }
    } onCancel: {
        race.cancelWork()
    }
}

/// Resumes a continuation exactly once, whichever side gets there first, and holds
/// the two tasks so the loser can be cancelled.
private final class Race<T: Sendable>: @unchecked Sendable {
    // @unchecked: every stored property is read and written under `lock`.
    private let lock = NSLock()
    private var continuation: CheckedContinuation<T?, Never>?
    private var work: Task<Void, Never>?
    private var timer: Task<Void, Never>?
    private var isFinished = false
    private var isCancelled = false

    func begin(_ continuation: CheckedContinuation<T?, Never>) {
        lock.withLock { self.continuation = continuation }
    }

    /// Records the tasks. Either may already have finished the race, or the caller
    /// may already be cancelled, before this runs, so both are checked here.
    func started(work: Task<Void, Never>, timer: Task<Void, Never>) {
        let (finished, cancelled) = lock.withLock { () -> (Bool, Bool) in
            self.work = work
            self.timer = timer
            return (isFinished, isCancelled)
        }
        if finished { timer.cancel() }
        if cancelled { work.cancel() }
    }

    func finish(_ value: T?) {
        let (pending, timer) = lock.withLock { () -> (CheckedContinuation<T?, Never>?, Task<Void, Never>?) in
            defer { continuation = nil }
            isFinished = true
            return (continuation, self.timer)
        }
        // Harmless when the timer is the one finishing: it has nothing left to do.
        timer?.cancel()
        pending?.resume(returning: value)
    }

    func cancelWork() {
        let work = lock.withLock { () -> Task<Void, Never>? in
            isCancelled = true
            return self.work
        }
        work?.cancel()
    }
}
