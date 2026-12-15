import Foundation
import SafetyServices
import SafetyTesting
import Testing

@testable import SafetyUI

@MainActor
@Suite("Optional tips")
struct SupportModelTests {

    @Test("Nothing is asked of the store until the screen loads")
    func nothingAtStart() {
        let store = StubTipping(options: [.found([StubTipping.small])])
        let model = SupportModel(tips: store)
        #expect(model.state == .idle)
        #expect(store.optionRequestCount == 0)
    }

    @Test("Loaded tips are offered as the store gave them")
    func loads() async {
        let model = SupportModel(tips: StubTipping(options: [.found([StubTipping.small, StubTipping.large])]))
        await model.load()
        #expect(model.state == .ready([StubTipping.small, StubTipping.large]))
    }

    @Test("No tips from the store is reported, never shown as an empty list")
    func emptyIsUnavailable() async {
        let model = SupportModel(tips: StubTipping(options: [.found([])]))
        await model.load()
        #expect(model.state == .unavailable)
    }

    @Test("Tips that cannot be loaded can be retried")
    func retry() async {
        let store = StubTipping(options: [.unavailable, .found([StubTipping.small])])
        let model = SupportModel(tips: store)
        await model.load()
        #expect(model.state == .unavailable)
        await model.load()
        #expect(model.state == .ready([StubTipping.small]))
        #expect(store.optionRequestCount == 2)
    }

    @Test("A tip that goes through says thank you")
    func thanks() async {
        let store = StubTipping(options: [.found([StubTipping.small])], tips: [.completed])
        let model = SupportModel(tips: store)
        await model.load()
        await model.tip(StubTipping.small)
        #expect(model.result == .thanks)
        #expect(model.inFlight == nil)
        #expect(store.tipped == [StubTipping.small])
    }

    @Test("A cancelled tip leaves nothing to say")
    func cancelled() async {
        let model = SupportModel(tips: StubTipping(options: [.found([StubTipping.small])], tips: [.cancelled]))
        await model.load()
        await model.tip(StubTipping.small)
        #expect(model.result == nil)
    }

    @Test("A pending tip and a failed tip are each reported as what they are")
    func pendingAndFailed() async {
        let model = SupportModel(tips: StubTipping(options: [.found([StubTipping.small])], tips: [.pending, .failed]))
        await model.load()
        await model.tip(StubTipping.small)
        #expect(model.result == .pending)
        await model.tip(StubTipping.small)
        #expect(model.result == .failed)
    }

    @Test("A new tip clears the result of the last one")
    func clearsOldResult() async {
        let model = SupportModel(tips: StubTipping(options: [.found([StubTipping.small])], tips: [.completed, .cancelled]))
        await model.load()
        await model.tip(StubTipping.small)
        #expect(model.result == .thanks)
        await model.tip(StubTipping.small)
        #expect(model.result == nil)
    }

    @Test("With no store at all, tips are unavailable rather than silently empty")
    func unavailableByDefault() async {
        let model = SupportModel(tips: Services.unavailable.tips)
        await model.load()
        #expect(model.state == .unavailable)
    }
}

@Suite("Support copy")
struct SupportCopyTests {

    private let keys = [
        "support.settings.row", "support.settings.footer", "support.title", "support.intro",
        "support.options.header", "support.state.loading", "support.state.unavailable",
        "support.retry", "support.privacy", "support.result.thanks", "support.result.pending",
        "support.result.failed", "support.option.accessibility",
    ]

    @Test("Every support string has a catalogue entry")
    func everyKeyResolves() {
        for key in keys { expectCatalogueEntry(key) }
        for result in [SupportModel.Result.thanks, .pending, .failed] {
            #expect(!SupportCopy.message(for: result).hasPrefix("support."))
        }
    }

    @Test("The screen says a tip is optional, unlocks nothing, and what it pays for")
    func introIsHonest() {
        let intro = SupportCopy.intro.lowercased()
        #expect(intro.contains("optional"))
        #expect(intro.contains("nothing to unlock"))
        #expect(intro.contains("developer"))
        #expect(SupportCopy.settingsFooter.lowercased().contains("optional"))
    }

    @Test("The screen says a tip leaves a receipt and a purchase history entry")
    func privacyNoteIsHonest() {
        let note = SupportCopy.privacyNote.lowercased()
        #expect(note.contains("receipt"))
        #expect(note.contains("purchase history"))
    }

    @Test("A tip button is read out with its name and price")
    func accessibilityLabel() {
        #expect(SupportCopy.accessibilityLabel(for: StubTipping.small) == "Small coffee, £0.99")
    }
}

/// A store that holds back its answers until the test releases them, so a test can act
/// while a purchase sheet is still showing or the products are still loading.
///
/// Every counter is `@MainActor`, like every call site in this file, so it needs no lock
/// of its own. The answers wait in a `Gate`, which carries the lock.
private final class HeldTipping: Tipping, @unchecked Sendable {
    private let optionsReply = Gate<TipOptionsOutcome>()
    private let tipReply = Gate<TipOutcome>()
    @MainActor private(set) var optionRequestCount = 0
    @MainActor private(set) var tipCount = 0

    @MainActor
    func options() async -> TipOptionsOutcome {
        optionRequestCount += 1
        return await optionsReply.wait()
    }

    @MainActor
    func tip(_ option: TipOption) async -> TipOutcome {
        tipCount += 1
        return await tipReply.wait()
    }

    /// Lets every waiting caller finish, so a test leaves nothing hanging.
    func release(options: TipOptionsOutcome = .unavailable, tip: TipOutcome = .cancelled) {
        optionsReply.open(with: options)
        tipReply.open(with: tip)
    }
}

@MainActor
@Suite("Optional tips while the store is still answering")
struct SupportModelInFlightTests {

    @Test("A second tap while the purchase sheet is showing cannot start a second purchase", .timeLimit(.minutes(1)))
    func doubleTap() async throws {
        let store = HeldTipping()
        defer { store.release() }
        let model = SupportModel(tips: store)

        let first = Task { await model.tip(StubTipping.small) }
        for _ in 0..<10_000 where store.tipCount == 0 { await Task.yield() }
        try #require(store.tipCount == 1)
        #expect(model.inFlight == StubTipping.small.id)

        await model.tip(StubTipping.large)
        #expect(store.tipCount == 1)
        #expect(model.inFlight == StubTipping.small.id)

        store.release(tip: .completed)
        await first.value
        #expect(model.inFlight == nil)
        #expect(model.result == .thanks)
    }

    @Test("Opening the screen again while tips are loading does not ask the store twice", .timeLimit(.minutes(1)))
    func loadWhileLoading() async throws {
        let store = HeldTipping()
        defer { store.release() }
        let model = SupportModel(tips: store)

        let first = Task { await model.load() }
        for _ in 0..<10_000 where store.optionRequestCount == 0 { await Task.yield() }
        try #require(model.state == .loading)

        await model.load()
        #expect(store.optionRequestCount == 1)

        store.release(options: .found([StubTipping.small]))
        await first.value
        #expect(model.state == .ready([StubTipping.small]))
    }
}
