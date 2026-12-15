import CoreLocation
import os
import SafetyDomain
import SafetyServices

/// One subsystem for every log line the adapters write, taken from the real bundle
/// identifier so the lines can be found under the app's own name in Console.
nonisolated let adapterLogSubsystem = Bundle.main.bundleIdentifier ?? "uk.co.example.safety"

/// Never logs a coordinate. Only that something went wrong.
nonisolated private let locationLog = Logger(subsystem: adapterLogSubsystem, category: "location")

/// One location snapshot, When In Use only (ADR-0005).
@MainActor
final class CoreLocationProvider: NSObject, LocationProviding, CLLocationManagerDelegate {

    private let manager = CLLocationManager()
    private var authorizationWaiters: [UUID: CheckedContinuation<LocationAuthorization, Never>] = [:]

    /// A reading at least this accurate is sent straight away. Anything coarser is
    /// held while the wait continues, in case a better one arrives in time.
    private static let goodAccuracyMetres: Double = 50

    override init() {
        super.init()
        manager.delegate = self
    }

    var authorization: LocationAuthorization {
        Self.map(manager.authorizationStatus, manager.accuracyAuthorization)
    }

    func requestWhenInUseAuthorization() async -> LocationAuthorization {
        // Once answered, iOS never shows the prompt again and sends no callback, so
        // asking again would wait for ever.
        guard manager.authorizationStatus == .notDetermined else { return authorization }
        // A caller that goes away (its task is cancelled) is answered with the state
        // as it stands, so a prompt that is never answered cannot hold it for ever.
        let id = UUID()
        return await withTaskCancellationHandler {
            await withCheckedContinuation { continuation in
                guard !Task.isCancelled else {
                    continuation.resume(returning: authorization)
                    return
                }
                authorizationWaiters[id] = continuation
                manager.requestWhenInUseAuthorization()
            }
        } onCancel: {
            Task { @MainActor in self.abandonAuthorizationWaiter(id) }
        }
    }

    private func abandonAuthorizationWaiter(_ id: UUID) {
        authorizationWaiters.removeValue(forKey: id)?.resume(returning: authorization)
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        // Called on the main thread, where the manager was created. The delegate
        // callback's own `manager` parameter is not Sendable and is deliberately
        // never touched here — `self.manager` is the same instance, and reading it
        // through `self` stays inside this type's isolation instead of sending a
        // non-Sendable value across the boundary.
        MainActor.assumeIsolated {
            guard self.manager.authorizationStatus != .notDetermined else { return }
            let answer = authorization
            let waiting = Array(authorizationWaiters.values)
            authorizationWaiters = [:]
            waiting.forEach { $0.resume(returning: answer) }
        }
    }

    func currentFix(timeout: Duration) async -> LocationFix? {
        // Never prompts. Starting updates while undetermined can show the system
        // dialog, and this is called from the alert path.
        guard authorization == .authorizedWhenInUse else { return nil }
        // The first reading is often cached or coarse. The best usable one seen so
        // far is held here, so that when the wait ends without a good reading the
        // alert still carries the best position there was, not none.
        let best = OSAllocatedUnfairLock<LocationFix?>(initialState: nil)
        let goodAccuracy = Self.goodAccuracyMetres
        let good = await firstResult(within: timeout) {
            do {
                for try await update in CLLocationUpdate.liveUpdates() {
                    guard let location = update.location else { continue }
                    let fix = LocationFix(
                        coordinate: Coordinate(latitude: location.coordinate.latitude, longitude: location.coordinate.longitude),
                        horizontalAccuracy: location.horizontalAccuracy,
                        timestamp: location.timestamp
                    )
                    guard fix.isUsable && fix.isFresh(at: Date()) else { continue }
                    best.withLock { held in
                        if let held, held.horizontalAccuracy < fix.horizontalAccuracy { return }
                        held = fix
                    }
                    // Good enough to send now. A coarser reading keeps the wait going
                    // until a better one arrives or the timeout ends it.
                    if fix.horizontalAccuracy <= goodAccuracy { return fix }
                }
            } catch is CancellationError {
                // `firstResult` cancels this task once the timeout elapses. That is
                // the normal, expected way this loop ends when no fix arrives in
                // time — not a failure worth logging.
            } catch {
                // The alert still goes, saying location is unavailable — the person
                // sees that on screen. This line is for diagnosis only.
                locationLog.error("Location updates ended with an error")
            }
            return nil
        }
        return good ?? best.withLock { $0 }
    }

    private static func map(_ status: CLAuthorizationStatus, _ accuracy: CLAccuracyAuthorization) -> LocationAuthorization {
        switch status {
        case .notDetermined: .notDetermined
        case .restricted: .restricted
        case .denied: .denied
        case .authorizedWhenInUse, .authorizedAlways:
            accuracy == .reducedAccuracy ? .authorizedReducedAccuracy : .authorizedWhenInUse
        @unknown default:
            // Treated as unusable with no action to offer, rather than as a state the
            // app might wrongly try to prompt from.
            .restricted
        }
    }
}
