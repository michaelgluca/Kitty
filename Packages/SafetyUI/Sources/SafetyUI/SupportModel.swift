import Foundation
import Observation
import SafetyServices

/// The optional tip jar behind Settings > Support Kitty G.
///
/// Entirely separate from everything else in the app. Nothing reads it, nothing waits
/// on it, and no feature depends on whether a tip was ever left. See ADR-0015.
@MainActor
@Observable
final class SupportModel {

    enum State: Equatable, Sendable {
        case idle
        case loading
        case ready([TipOption])
        /// Tips cannot be offered right now. The screen says so and offers a retry.
        case unavailable
    }

    /// What happened to the last tip. A cancelled purchase leaves no result: the person
    /// changed their mind, and there is nothing to tell them.
    enum Result: Equatable, Sendable {
        case thanks
        case pending
        case failed
    }

    private(set) var state: State = .idle
    private(set) var result: Result?
    /// The tip whose purchase sheet is showing. Every tip button is disabled meanwhile,
    /// so one tap can never become two purchases.
    private(set) var inFlight: TipOption.ID?

    private let tips: any Tipping

    init(tips: any Tipping) {
        self.tips = tips
    }

    func load() async {
        if state == .loading { return }
        state = .loading
        switch await tips.options() {
        case let .found(options) where !options.isEmpty: state = .ready(options)
        case .found, .unavailable: state = .unavailable
        }
    }

    func tip(_ option: TipOption) async {
        guard inFlight == nil else { return }
        inFlight = option.id
        result = nil
        let outcome = await tips.tip(option)
        inFlight = nil
        switch outcome {
        case .completed: result = .thanks
        case .pending: result = .pending
        case .failed: result = .failed
        case .cancelled: result = nil
        }
    }
}
