import Foundation

/// A phone number the user chose, kept as the digits and symbols needed to dial.
///
/// Deliberately permissive about format. Numbers arrive from the system contact
/// picker in whatever shape the user saved them, and rejecting a number a person
/// deliberately chose as an emergency contact would be worse than dialling
/// something the network then refuses.
public struct PhoneNumber: Hashable, Sendable, Codable {
    public let raw: String

    /// ASCII digits plus a leading `+`, suitable for a `tel:` or `sms:` URL.
    public let dialable: String

    /// Numbers in Ofcom's reserved drama range (07700 900000–900999) cannot reach a
    /// real subscriber, so they are safe in tests and in Test Mode.
    public var isReservedForDrama: Bool {
        let digits = dialable.drop { $0 == "+" }
        let national: Substring
        if digits.hasPrefix("44") {
            national = "0" + digits.dropFirst(2)
        } else {
            national = Substring(digits)
        }
        guard national.count == 11, national.hasPrefix("07700") else { return false }
        let block = national.dropFirst(5)
        return block.hasPrefix("900")
    }

    public init?(_ raw: String) {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        // The plus counts wherever it sits before the first digit: people save
        // "(+44) 7700 900001", and reading that as a national number starting 44
        // would text and call nobody.
        let lead = trimmed.prefix { Self.asciiDigit($0) == nil }
        let hasPlus = lead.contains("+")
        let digits = Self.withoutUKTrunkZero(String(trimmed.compactMap(Self.asciiDigit)), hasPlus: hasPlus)
        // Three digits is the shortest real service number in the UK — 101, the
        // police non-emergency line. An earlier five-digit minimum silently made 101
        // impossible to call.
        //
        // Whether a number is acceptable as a *trusted contact* is a separate, stricter
        // question — an emergency short code must never become one — and is decided
        // where contacts are chosen, not here.
        guard digits.count >= 3 else { return nil }

        self.raw = trimmed
        self.dialable = (hasPlus ? "+" : "") + digits
    }

    /// The ASCII digit a character stands for, or `nil` when it is not a decimal digit.
    ///
    /// A contact saved with Arabic-Indic or fullwidth digits is the same number, but a
    /// `tel:` URL takes ASCII only, so those are converted. Characters that merely carry
    /// a numeric value, such as a vulgar fraction or a CJK numeral, are not digits of a
    /// phone number and are dropped.
    private static func asciiDigit(_ character: Character) -> Character? {
        let scalars = character.unicodeScalars
        guard scalars.count == 1, let scalar = scalars.first,
              scalar.properties.generalCategory == .decimalNumber,
              let value = character.wholeNumberValue, (0...9).contains(value)
        else { return nil }
        return Character(String(value))
    }

    /// "+44 07700 900001" and "0044 07700 900001" carry the national trunk 0 after
    /// the country code. Dialled like that the call does not connect, so the 0 is
    /// dropped here, where every number is built, and not only where contacts are
    /// chosen. No UK national significant number starts with 0.
    private static func withoutUKTrunkZero(_ digits: String, hasPlus: Bool) -> String {
        if hasPlus, digits.hasPrefix("440") { return "44" + digits.dropFirst(3) }
        if !hasPlus, digits.hasPrefix("00440") { return "0044" + digits.dropFirst(5) }
        return digits
    }

    private enum CodingKeys: String, CodingKey {
        case raw, dialable
    }

    /// Re-derives `dialable` from `raw` instead of trusting what was stored, so a
    /// contact saved by a build that normalised a number wrongly is repaired when it
    /// is next loaded. The stored `dialable` is the fallback, because failing to
    /// decode one number would make the whole contact list unreadable.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let raw = try container.decode(String.self, forKey: .raw)
        let stored = try container.decode(String.self, forKey: .dialable)
        if let derived = PhoneNumber(raw) {
            self = derived
        } else if let fallback = PhoneNumber(stored) {
            self.init(raw: raw, dialable: fallback.dialable)
        } else {
            throw DecodingError.dataCorruptedError(
                forKey: .raw, in: container, debugDescription: "Not a phone number"
            )
        }
    }

    /// Memberwise, for values that are valid by construction. Private, so everything
    /// else still goes through the validating initialiser.
    private init(raw: String, dialable: String) {
        self.raw = raw
        self.dialable = dialable
    }

    /// A number in Ofcom's reserved drama range, 07700 900000–900999.
    ///
    /// Total by construction: any suffix is clamped into the range, so Test Mode can
    /// rely on it without a force unwrap, and it can never produce a real number.
    public static func drama(_ suffix: Int) -> PhoneNumber {
        let clamped = String(min(max(suffix, 0), 999))
        let block = String(repeating: "0", count: 3 - clamped.count) + clamped
        return PhoneNumber(raw: "07700 900\(block)", dialable: "07700900\(block)")
    }
}

public extension PhoneNumber {

    /// Opens the dialler. Always `tel:`, never `telprompt:` — `telprompt:` skips the
    /// system's own call confirmation, which is the second safeguard behind the app's.
    var callURL: URL? { URL(string: "tel:\(dialable)") }

    /// Opens Messages to this number with nothing pre-filled.
    ///
    /// The documented `sms:` scheme takes a number only; Apple's reference says the URL
    /// "must not include any message text". The widely copied `&body=` is undocumented,
    /// and the 2023 build used it wrongly. Nothing is appended.
    var textURL: URL? { URL(string: "sms:\(dialable)") }
}
