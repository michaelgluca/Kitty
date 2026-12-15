import Foundation

/// How a search query is compared with the pack's text: deterministic, offline, and the
/// same on every phone.
public enum SearchText {

    /// Fixed, never the device's. The same query must find the same help on every phone
    /// and in every test run, and a phone set to Turkish must not fold "I" to a dotless
    /// "ı" and miss "STALKING". The pack is written in British English.
    static let locale = Locale(identifier: "en_GB")

    /// Removed on both sides before comparing, so "women's" typed with iOS smart
    /// punctuation finds "Women's Aid", the pack's own curly apostrophes are found with a
    /// straight one, and "womens" finds both.
    static let apostrophes: Set<Character> = ["'", "\u{2018}", "\u{2019}", "\u{02BC}"]

    /// Case, diacritics and full-width forms folded; apostrophes removed.
    static func normalise(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: locale)
            .filter { !apostrophes.contains($0) }
    }

    /// The words to search for: normalised, split on whitespace, with the punctuation
    /// around each word trimmed (curly quotes like "\u{201C}stalking\u{201D}," become "stalking").
    /// Empty when nothing searchable was typed, which is then no search at all rather than a search for nothing.
    static func words(in query: String) -> [String] {
        normalise(query)
            .split(whereSeparator: { $0.isWhitespace })
            .map { $0.trimmingCharacters(in: .punctuationCharacters) }
            .filter { !$0.isEmpty }
    }

    /// Whether a query is a search at all. Only spaces or punctuation is not: it is no
    /// search, rather than a search for nothing, and no screen should claim one.
    public static func isSearch(_ query: String) -> Bool {
        !words(in: query).isEmpty
    }

    /// A piece of text as the words in it: normalised, then split wherever a character
    /// is neither a letter nor a digit, so "self-harm" is "self" and "harm".
    static func tokens(in text: String) -> [String] {
        normalise(text)
            .split(whereSeparator: { !$0.isLetter && !$0.isNumber })
            .map(String.init)
    }

    /// Whether every word typed begins a word in one of the fields. No words matches
    /// everything.
    ///
    /// The start of a word, not any part of one: "men" must find the Men's Advice Line
    /// and not every service with "women" in its name, which is what matching anywhere
    /// in a word did. Typing part of a word still works, so "stalk" finds "stalking".
    ///
    /// A word written both joined and apart is found either way. "cyber flashing" finds
    /// "cyberflashing" because the words typed are also tried run together, and
    /// "cyberflashing" finds "cyber flashing" because each pair of neighbouring words in
    /// a field is also tried run together. Fields are kept apart, so one word can never
    /// match across two fields.
    public static func contains(_ words: [String], in fields: [String]) -> Bool {
        guard !words.isEmpty else { return true }
        var starts: [String] = []
        for field in fields {
            let tokens = tokens(in: field)
            starts.append(contentsOf: tokens)
            starts.append(contentsOf: zip(tokens, tokens.dropFirst()).map { $0 + $1 })
        }
        // A typed word with punctuation inside it ("non-molestation") is its parts.
        let typed = words.flatMap(tokens(in:))
        guard !typed.isEmpty else { return true }
        func begins(_ word: String) -> Bool { starts.contains { $0.hasPrefix(word) } }
        if typed.allSatisfy(begins) { return true }
        return typed.count > 1 && begins(typed.joined())
    }
}
