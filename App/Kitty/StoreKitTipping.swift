import SafetyServices
import StoreKit
import os

/// The tips on offer, by their product IDs in App Store Connect.
///
/// This is the one place to change them. Each must be created in App Store Connect as
/// a Consumable in-app purchase with exactly this ID; the name and price shown in the
/// app come from App Store Connect, not from here. An ID listed here that App Store
/// Connect does not know is simply not shown. See ADR-0015.
///
/// To try tips in the simulator without App Store Connect, choose `Config/Tips.storekit`
/// under Edit Scheme > Run > Options > StoreKit Configuration. Its IDs match these.
enum TipProducts {
    static let ids: [String] = [
        "kittyg.tip.small",
        "kittyg.tip.medium",
        "kittyg.tip.large",
    ]
}

/// Failures loading or buying a tip, worth knowing about without a device attached.
/// Never carries anything about the person, only that a step failed.
private let tipLogger = Logger(
    subsystem: Bundle.main.bundleIdentifier ?? "uk.co.example.safety",
    category: "tips"
)

/// Optional tips through Apple's in-app purchase, as App Review Guideline 3.1.1
/// requires for tips to a developer. Apple handles the payment; the app never sees
/// who tipped, and no tip unlocks anything.
struct StoreKitTipping: Tipping {

    let productIDs: [String]

    func options() async -> TipOptionsOutcome {
        guard !productIDs.isEmpty, AppStore.canMakePayments else { return .unavailable }
        do {
            let products = try await Product.products(for: productIDs)
            let options = products
                .filter { $0.type == .consumable }
                .sorted { $0.price < $1.price }
                .map { TipOption(id: $0.id, displayName: $0.displayName, displayPrice: $0.displayPrice) }
            return options.isEmpty ? .unavailable : .found(options)
        } catch {
            tipLogger.error("Tip options could not be loaded.")
            return .unavailable
        }
    }

    func tip(_ option: TipOption) async -> TipOutcome {
        do {
            guard let product = try await Product.products(for: [option.id]).first else {
                tipLogger.error("A tip product was offered but could not be found again.")
                return .failed
            }
            guard let presenter = Presenter.topViewController() else { return .failed }
            switch try await product.purchase(confirmIn: presenter) {
            case let .success(verification):
                // A tip unlocks nothing, so there is nothing to withhold when Apple's
                // signature cannot be verified. Either way the transaction is
                // finished, or the store would hand it back at every launch.
                await TipTransactions.finish(verification)
                return .completed
            case .userCancelled:
                return .cancelled
            case .pending:
                return .pending
            @unknown default:
                return .failed
            }
        } catch {
            tipLogger.error("A tip purchase failed.")
            return .failed
        }
    }
}

/// Tips that complete away from the purchase sheet, such as an Ask to Buy approval
/// that arrives later, are delivered through `Transaction.updates`. They are finished
/// as they arrive so the store stops handing them back.
enum TipTransactions {

    static func finishAsTheyArrive(productIDs: [String]) -> Task<Void, Never> {
        Task(priority: .background) {
            // Anything left unfinished by an earlier launch, such as a tip approved
            // while the app was closed, first.
            for await unfinished in Transaction.unfinished where productIDs.contains(unfinished.unsafePayloadValue.productID) {
                await finish(unfinished)
            }
            for await update in Transaction.updates where productIDs.contains(update.unsafePayloadValue.productID) {
                await finish(update)
            }
        }
    }

    static func finish(_ result: VerificationResult<Transaction>) async {
        switch result {
        case let .verified(transaction):
            await transaction.finish()
        case let .unverified(transaction, _):
            tipLogger.error("A tip transaction could not be verified.")
            await transaction.finish()
        }
    }
}
