import Foundation

/// A WGS-84 coordinate.
///
/// Deliberately not `CLLocationCoordinate2D`: this type crosses to watchOS and, in
/// concept, to the Kotlin port. CoreLocation is converted at the service boundary.
public struct Coordinate: Hashable, Sendable, Codable {
    public let latitude: Double
    public let longitude: Double

    public init(latitude: Double, longitude: Double) {
        self.latitude = latitude
        self.longitude = longitude
    }

    public var isPlausible: Bool {
        guard latitude >= -90, latitude <= 90, longitude >= -180, longitude <= 180 else { return false }
        // data.police.uk emits (0, 0) for withheld points, which otherwise plots in
        // the Gulf of Guinea. Treat null island as missing data everywhere.
        return !(latitude == 0 && longitude == 0)
    }
}

/// A location reading, with enough context to decide whether it is worth using.
public struct LocationFix: Hashable, Sendable {
    public let coordinate: Coordinate
    /// Horizontal accuracy in metres. Negative means invalid.
    public let horizontalAccuracy: Double
    public let timestamp: Date

    public init(coordinate: Coordinate, horizontalAccuracy: Double, timestamp: Date) {
        self.coordinate = coordinate
        self.horizontalAccuracy = horizontalAccuracy
        self.timestamp = timestamp
    }

    /// Reduced accuracy — the user's Precise Location switch off — yields readings
    /// on the order of 5 km. That cannot support "here is where I am", so it is
    /// surfaced honestly as unusable rather than sent as though it were a location.
    public static let usableAccuracyThreshold: Double = 1_000

    public var isUsable: Bool {
        coordinate.isPlausible && horizontalAccuracy >= 0 && horizontalAccuracy <= Self.usableAccuracyThreshold
    }

    /// iOS often hands back a cached reading first, and it can be minutes old. An old
    /// position sent as "where I am" is worse than none, because it reads as current.
    public static let maximumAge: TimeInterval = 120

    /// How far after `now` a reading may be timestamped and still be believed. The
    /// clocks can disagree by a moment; a reading from minutes ahead is a fault.
    public static let maximumClockSkew: TimeInterval = 5

    /// Whether this reading is recent enough to send at `now`. A reading timestamped
    /// slightly after `now` counts as fresh; one from further in the future does
    /// not, because its real age is unknown.
    public func isFresh(at now: Date) -> Bool {
        let age = now.timeIntervalSince(timestamp)
        return age <= Self.maximumAge && age >= -Self.maximumClockSkew
    }

    /// The accuracy to state in a message, in whole metres, rounded up so the
    /// message never claims more precision than the reading has: to the next 5 m
    /// below 100 m, and to the next 50 m from there. `nil` for an invalid accuracy.
    public var statedAccuracyMetres: Int? {
        guard horizontalAccuracy.isFinite, horizontalAccuracy >= 0 else { return nil }
        let step: Double = horizontalAccuracy < 100 ? 5 : 50
        let rounded = (horizontalAccuracy / step).rounded(.up) * step
        // Bounded before converting, so no value can overflow Int.
        return Int(min(max(rounded, 5), 100_000))
    }
}
