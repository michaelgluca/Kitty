import Foundation
import SafetyDomain

/// Which part of the UK a service actually covers.
///
/// Modelled explicitly because getting this wrong is a real harm. The National
/// Domestic Abuse Helpline covers England; Wales, Scotland and Northern Ireland each
/// run their own. British Transport Police covers Great Britain, not the UK —
/// Northern Ireland is excluded. The Met covers London, not England.
///
/// Where an operator does not state its coverage, `SupportService.coverage` is `nil`
/// and no label is shown. Presenting a nation the operator has not claimed would be
/// inventing a fact.
public enum Coverage: String, Codable, Sendable, CaseIterable {
    case unitedKingdom
    case greatBritain
    case england
    case englandAndWales
    case wales
    case scotland
    case northernIreland
    case london
}

public enum ServiceKind: String, Codable, Sendable {
    case helpline
    case charity
    case information
    case reporting
}

public enum DaySet: String, Codable, Sendable {
    case weekdays
    case weekends
    case everyDay

    /// `day` is a Calendar weekday number, where 1 is Sunday and 7 is Saturday.
    func contains(calendarWeekday day: Int) -> Bool {
        switch self {
        case .weekdays: (2...6).contains(day)
        case .weekends: day == 1 || day == 7
        case .everyDay: (1...7).contains(day)
        }
    }
}

/// One span of opening hours on a set of days, in UK local time.
///
/// `closeHour` is exclusive and may be 24, meaning "until midnight". Windows that
/// cross midnight are deliberately not supported: no service in the pack needs one,
/// and a half-supported case is worse than a clearly rejected one.
public struct OpeningWindow: Codable, Sendable, Equatable {
    public let days: DaySet
    public let openHour: Int
    public let closeHour: Int

    public init(days: DaySet, openHour: Int, closeHour: Int) {
        self.days = days
        self.openHour = openHour
        self.closeHour = closeHour
    }

    var isPlausible: Bool {
        (0...23).contains(openHour) && (1...24).contains(closeHour) && openHour < closeHour
    }
}

/// When a service can actually be reached.
///
/// A user in crisis at 2am who taps a service that is shut has been failed. Hours are
/// data rather than prose so the UI can show a closed state instead of a dead end.
public enum Availability: Sendable, Equatable {
    case allHours
    /// Hours too irregular to model honestly — Galop's, for example, change by day,
    /// close for lunch and close early on the first Thursday of the month. Shown as
    /// "check their website" rather than flattened into something wrong.
    case seeWebsite
    case schedule([OpeningWindow])
}

// Hand-written so the JSON reads naturally and so implausible hours fail loudly at
// load time. A typo such as openHour 17, closeHour 7 would otherwise make a line read
// as permanently closed — a silent content error with real consequences.
extension Availability: Codable {
    private enum Keys: String, CodingKey { case schedule }

    public init(from decoder: any Decoder) throws {
        if let single = try? decoder.singleValueContainer(), let raw = try? single.decode(String.self) {
            switch raw {
            case "allHours": self = .allHours
            case "seeWebsite": self = .seeWebsite
            default:
                throw DecodingError.dataCorruptedError(in: single, debugDescription: "Unknown availability \"\(raw)\"")
            }
            return
        }
        let keyed = try decoder.container(keyedBy: Keys.self)
        let windows = try keyed.decode([OpeningWindow].self, forKey: .schedule)
        guard !windows.isEmpty else {
            throw DecodingError.dataCorruptedError(forKey: .schedule, in: keyed, debugDescription: "A schedule needs at least one window")
        }
        guard windows.allSatisfy(\.isPlausible) else {
            throw DecodingError.dataCorruptedError(forKey: .schedule, in: keyed, debugDescription: "Implausible opening hours")
        }
        self = .schedule(windows)
    }

    public func encode(to encoder: any Encoder) throws {
        switch self {
        case .allHours:
            var c = encoder.singleValueContainer(); try c.encode("allHours")
        case .seeWebsite:
            var c = encoder.singleValueContainer(); try c.encode("seeWebsite")
        case let .schedule(windows):
            var c = encoder.container(keyedBy: Keys.self)
            try c.encode(windows, forKey: .schedule)
        }
    }
}

public struct SupportService: Codable, Sendable, Identifiable, Equatable {
    public let id: String
    public let name: String
    public let kind: ServiceKind
    /// `nil` when the operator does not state its coverage. No label is shown.
    public let coverage: Coverage?
    /// Who the service is for, where it is restricted — "Women", "Aged 18 and over".
    /// Shown so nobody is sent to a line that will turn them away.
    public let audience: String?
    public let summary: String
    /// A VOICE number, written as the operator publishes it ("0808 2000 247") so it
    /// is readable under stress and can be dialled by hand. Absent when the service
    /// has no telephone line — Women's Aid runs none.
    ///
    /// Never a text-only destination. A text number in this field would be rendered
    /// as a call button: a "Text 999" card carrying 999 here would place a VOICE call
    /// for someone who cannot speak.
    public let phone: String?
    /// A TEXT destination — British Transport Police's 61016, for example. Kept in a
    /// separate field from `phone` and rendered as a Text action, never a call, so a
    /// text-only number can never be dialled as a voice call by mistake.
    public let textNumber: String?
    /// What someone must know before texting: cost, whether it shows on a bill, and
    /// when it fails. BTP warns 61016 may carry a small charge and will not work if
    /// premium numbers are blocked or the phone has no credit.
    public let textNote: String?
    public let url: String
    public let availability: Availability
    /// Stated only when the operator itself says so — for example, that a call does
    /// not appear on an itemised bill. Never inferred from a freephone prefix.
    public let billingNote: String?
    /// The operator's own page this entry was verified against.
    public let source: String
    public let attribution: String?
    /// What this is about, for the topic chips. Never empty for a service or a reporting
    /// route, and always empty for a refuge route, which the Refuges screen lists by
    /// nation alone (both checked at load).
    public let topics: [Topic]
}

/// One of the ways to reach 999 in the UK.
///
/// Deliberately has no dialable number. These are explanations of routes, and a
/// route such as text-to-999 must never be rendered as a call button.
public struct EmergencyRoute: Codable, Sendable, Identifiable, Equatable {
    public let id: String
    public let name: String
    public let detail: String
    /// Set when the route needs something done in advance — text-to-999 requires
    /// registration, and an app cannot register the user or verify that they did.
    public let prerequisite: String?
    public let learnMoreURL: String?
}

/// An Apple safety feature worth setting up before it is needed.
public struct SafetyGuide: Codable, Sendable, Identifiable, Equatable {
    public let id: String
    public let title: String
    public let summary: String
    /// Numbered setup steps, as the Settings paths appear on iOS 26 and later.
    public let steps: [String]
    /// How to use it when it is needed, where that differs from setting it up.
    public let howToUse: String?
    /// A trade-off the user must understand before switching the feature on. Medical
    /// ID's "Show When Locked", for instance, lets anyone holding the phone read the
    /// named emergency contacts without the passcode.
    public let caution: String?
    /// Models, iOS version and UK availability.
    public let requirements: String?
    public let url: String
}

/// A page the person can read for themselves: the government's or the legislation's own.
public struct ContentSource: Codable, Sendable, Equatable {
    /// The page's own name, shown as the link text.
    public let title: String
    public let url: String
}

/// One fact about the law, and where it is true.
public struct RightsPoint: Codable, Sendable, Equatable {
    public let text: String
    /// Never empty (checked at load). The law differs by nation, so a point that names
    /// none would be a claim about nowhere in particular.
    public let nations: [Nation]
}

/// A number a rights topic tells the person to ring, so it can be a button and not
/// only digits inside a paragraph.
public struct NamedNumber: Codable, Sendable, Equatable {
    /// Who answers. Shown above the button and used in the call confirmation.
    public let name: String
    public let phone: String
    /// When the line is open, or when to use this number. Optional.
    public let note: String?
}

/// A right, explained in plain English. General information, not legal advice.
public struct RightsTopic: Codable, Sendable, Identifiable, Equatable {
    public let id: String
    public let title: String
    public let summary: String
    public let points: [RightsPoint]
    public let whatYouCanDo: String
    /// The numbers `whatYouCanDo` names, each as something to tap. Absent when the
    /// topic names none. The prose keeps the numbers too, so it reads whole.
    public let contacts: [NamedNumber]?
    /// How the nations differ, where they do.
    public let nationDifferences: String?
    public let sources: [ContentSource]
    /// What this is about, for the topic chips on Learn. Never empty and never `general`
    /// (checked at load).
    public let topics: [Topic]
}

/// Why the refuges list shows services and never addresses.
public struct RefugeNote: Codable, Sendable, Equatable {
    public let text: String
    public let source: ContentSource
}

public struct ContentPack: Codable, Sendable, Equatable {
    public let version: Int
    public let reviewedOn: String
    /// The number the 999 button dials, after confirmation. Content rather than code,
    /// so no emergency number is ever a literal in Swift (CI enforces this) and the
    /// Android port reads the same value.
    public let emergencyNumber: String
    public let emergencyRoutes: [EmergencyRoute]
    public let services: [SupportService]
    /// Official routes for reporting a crime. Every one is a link or a number
    /// belonging to the police or a charity; the app never collects a report itself.
    ///
    /// Read through `reporting(for:)`, never directly, so the UK gate cannot be
    /// bypassed by accident.
    let reporting: [SupportService]
    public let guides: [SafetyGuide]
    public let rights: [RightsTopic]
    /// The services that place women in refuge, per nation — never refuge addresses,
    /// which are confidential (ADR-0013). Read through `refuges(for:)`.
    public let refuges: [SupportService]
    public let refugeNote: RefugeNote
}

public extension ContentPack {

    /// The crime-reporting routes to show, given where the user appears to be.
    ///
    /// Empty outside the UK. App Store Review Guideline 1.7 requires that apps for
    /// reporting alleged criminal activity "involve local law enforcement, and can
    /// only be offered in countries or regions where such involvement is present".
    /// These routes involve only UK police, so outside the UK they are withheld
    /// entirely rather than shown with a caveat.
    func reporting(for region: RegionStance) -> [SupportService] {
        region.isUnitedKingdom ? reporting : []
    }

    /// The refuge routes for people in `nation`. A route with no coverage is never
    /// returned; validation rejects one at load.
    func refuges(for nation: Nation) -> [SupportService] {
        refuges.filter { $0.coverage?.includes(nation) == true }
    }
}
