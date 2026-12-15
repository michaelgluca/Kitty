import Foundation
import SafetyDomain

public extension ContentPack {

    /// Checks the decoder cannot express. A failure is a content bug caught at load
    /// time and in CI, rather than a blank row, or a rule shown to the wrong nation.
    ///
    /// Points, coverage and topic tags are checked before per-nation completeness, so a defect is
    /// reported by name rather than as a nation that merely looks empty because of it.
    ///
    /// Ids must be unique across rights, guides, refuges, services, reporting routes and
    /// emergency routes. A refuge route is
    /// often the same organisation as a helpline in `services`, so refuge ids carry a
    /// `refuge-` prefix (`refuge-national-domestic-abuse-helpline`). Reusing the service
    /// id would fail this check, and with it `ContentLoader.loadUK()` and every tab.
    func validate() throws {
        func fail(_ reason: String) -> ContentLoader.Failure { .malformed(reason) }

        // Topic tags decide what a person sees under a chip, so an untagged item would
        // vanish the moment any chip is chosen. A repeated tag would pass the pinned
        // test's `Set` comparison unnoticed, and is never intentional. `general` means
        // "for anyone in distress", which only a service can be.
        func checkTags(_ tags: [Topic], of item: String, allowsGeneral: Bool) throws {
            if tags.isEmpty { throw fail("\(item) has no topics") }
            if Set(tags).count != tags.count { throw fail("\(item) has a duplicate topic") }
            if !allowsGeneral, tags.contains(.general) { throw fail("\(item) is tagged general") }
        }

        for topic in rights {
            if topic.points.isEmpty { throw fail("rights topic \(topic.id) has no points") }
            if topic.sources.isEmpty { throw fail("rights topic \(topic.id) has no sources") }
            if topic.points.contains(where: { $0.nations.isEmpty }) { throw fail("a point in \(topic.id) names no nation") }
            try checkTags(topic.topics, of: "rights topic \(topic.id)", allowsGeneral: false)
        }
        for guide in guides where guide.steps.isEmpty {
            throw fail("guide \(guide.id) has no steps")
        }
        // Refuge routes are listed by nation alone.
        for route in refuges {
            if route.coverage == nil { throw fail("refuge route \(route.id) names no nation") }
            if !route.topics.isEmpty { throw fail("refuge route \(route.id) has topics; refuges are listed by nation only") }
        }
        for service in services {
            try checkTags(service.topics, of: "service \(service.id)", allowsGeneral: true)
        }
        for route in reporting {
            try checkTags(route.topics, of: "reporting route \(route.id)", allowsGeneral: false)
        }
        for nation in Nation.allCases where refuges(for: nation).isEmpty {
            throw fail("no refuge route for \(nation.rawValue)")
        }
        // A blank name is a blank row, and a link that is not https, or a number the
        // dialler cannot read, is a button that does nothing when someone needs it.
        func checkLink(_ url: String, of item: String) throws {
            guard let parsed = URL(string: url), parsed.scheme == "https", parsed.host?.isEmpty == false else {
                throw fail("\(item) has a link that is not an https address")
            }
        }
        func checkNumber(_ number: String?, of item: String) throws {
            guard let number else { return }
            if PhoneNumber(number) == nil { throw fail("\(item) has a number that cannot be dialled") }
        }
        func checkName(_ name: String, of item: String) throws {
            if name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { throw fail("\(item) has no name") }
        }
        for (label, entries) in [("service", services), ("reporting route", reporting), ("refuge route", refuges)] {
            for entry in entries {
                let item = "\(label) \(entry.id)"
                try checkName(entry.name, of: item)
                try checkLink(entry.url, of: item)
                try checkNumber(entry.phone, of: item)
                try checkNumber(entry.textNumber, of: item)
            }
        }
        for route in emergencyRoutes {
            try checkName(route.name, of: "emergency route \(route.id)")
            if let url = route.learnMoreURL { try checkLink(url, of: "emergency route \(route.id)") }
        }
        for guide in guides {
            try checkName(guide.title, of: "guide \(guide.id)")
            try checkLink(guide.url, of: "guide \(guide.id)")
        }
        for topic in rights {
            try checkName(topic.title, of: "rights topic \(topic.id)")
            for source in topic.sources { try checkLink(source.url, of: "rights topic \(topic.id)") }
            for contact in topic.contacts ?? [] {
                try checkName(contact.name, of: "a number in rights topic \(topic.id)")
                // Required here, unlike a service's optional phone: an entry exists
                // only to be rung.
                if PhoneNumber(contact.phone) == nil {
                    throw fail("rights topic \(topic.id) has a number that cannot be dialled")
                }
            }
        }
        try checkLink(refugeNote.source.url, of: "the refuge note")
        // The 999 button dials this. A value the dialler cannot read would remove the
        // button with nothing on screen to say why.
        if PhoneNumber(emergencyNumber) == nil { throw fail("the emergency number cannot be dialled") }

        // The review date is what the staleness check reads, so one that cannot be
        // read would switch that check off without anyone noticing.
        if reviewedDate == nil { throw fail("the review date is not a date written as YYYY-MM-DD") }

        let ids = rights.map(\.id) + guides.map(\.id) + refuges.map(\.id) + services.map(\.id)
            + reporting.map(\.id) + emergencyRoutes.map(\.id)
        if Set(ids).count != ids.count { throw fail("duplicate content ids") }
    }
}

public extension ContentPack {

    /// How long the pack may go without a full review before the build says so.
    ///
    /// The law and the helplines in this pack change: a pilot ends, a scheme is renamed,
    /// a line changes its hours. A year is the longest any of it should stand unread.
    static let reviewLimitDays = 365

    /// The day the pack was last reviewed, at midnight UTC. `nil` if `reviewedOn` is not
    /// a real date written as YYYY-MM-DD, which validation rejects.
    var reviewedDate: Date? {
        let parts = reviewedOn.split(separator: "-", omittingEmptySubsequences: false)
        guard parts.count == 3, parts[0].count == 4, parts[1].count == 2, parts[2].count == 2,
              let year = Int(parts[0]), let month = Int(parts[1]), let day = Int(parts[2])
        else { return nil }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        let components = DateComponents(year: year, month: month, day: day)
        // `date(from:)` rolls 31 February over into March, so the result is compared
        // with what was asked for.
        guard let date = calendar.date(from: components),
              calendar.dateComponents([.year, .month, .day], from: date) == components
        else { return nil }
        return date
    }

    /// Whole days from the review to `now`. Negative if the review is dated in the future.
    func daysSinceReview(asOf now: Date) -> Int? {
        guard let reviewedDate else { return nil }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        return calendar.dateComponents([.day], from: reviewedDate, to: now).day
    }

    /// Whether the pack is due a review: older than the limit, dated in the future, or
    /// carrying a date that cannot be read. A test runs this against the real clock, so
    /// the pack cannot age silently.
    func isReviewOverdue(asOf now: Date, limitDays: Int = ContentPack.reviewLimitDays) -> Bool {
        guard let days = daysSinceReview(asOf: now) else { return true }
        return days < 0 || days > limitDays
    }
}
