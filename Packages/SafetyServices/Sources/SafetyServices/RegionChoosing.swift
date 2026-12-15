import Foundation
import SafetyDomain

/// Where the app believes the person is, and their own say over it.
///
/// Inference from the device can be wrong: a phone set to another region while its
/// owner lives in London would otherwise hide 999 and every UK service with no way
/// back. An explicit choice always wins, and can always be cleared again.
public protocol RegionChoosing: Sendable {
    /// The stance to use now: the explicit choice if there is one, otherwise whatever
    /// the device suggests.
    func current() -> RegionStance
    /// The explicit choice, or `nil` when the person has not made one.
    func storedChoice() -> RegionStance?
    /// Saves an explicit choice, or clears it with `nil` to go back to inference.
    func setChoice(_ stance: RegionStance?)
}

/// Holds the choice in memory only. The default for previews and tests; the app
/// supplies its own, which remembers the choice across launches.
public final class InMemoryRegionChoice: RegionChoosing, @unchecked Sendable {
    private let lock = NSLock()
    private let inferred: RegionStance
    private var choice: RegionStance?

    /// `inferred` stands in for what the device suggests. It defaults to the non-UK
    /// stance, like the environment: claiming the UK without evidence would show
    /// 999 to someone who could be anywhere.
    public init(inferred: RegionStance = .elsewhere(countryCode: nil), choice: RegionStance? = nil) {
        self.inferred = inferred
        self.choice = choice
    }

    public func current() -> RegionStance { lock.withLock { choice ?? inferred } }
    public func storedChoice() -> RegionStance? { lock.withLock { choice } }
    public func setChoice(_ stance: RegionStance?) { lock.withLock { choice = stance } }
}
