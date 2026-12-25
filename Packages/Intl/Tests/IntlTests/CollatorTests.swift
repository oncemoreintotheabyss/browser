import Intl
import Testing

@Suite struct CollatorTests {
  static func collator(
    _ locale: String = "en", usage: CollatorUsage = .sort,
    sensitivity: CollatorSensitivity = .variant, ignorePunctuation: Bool = false,
    numeric: Bool = false, caseFirst: CollatorCaseFirst = .false, collation: String = "default"
  ) -> Collator {
    Collator(
      CollatorOptions(
        locale: locale, usage: usage, sensitivity: sensitivity,
        ignorePunctuation: ignorePunctuation, numeric: numeric, caseFirst: caseFirst,
        collation: collation))
  }

  @Test func sortsLettersAlphabeticallyLowercaseFirst() {
    let letters = ["b", "A", "a", "C", "B"]
    let sorted = letters.sorted { Self.collator().compare($0, $1) < 0 }
    #expect(sorted == ["a", "A", "b", "B", "C"])
  }

  @Test func canonicallyEquivalentStringsAreEqual() {
    #expect(Self.collator().compare("o\u{308}", "\u{F6}") == 0)
    #expect(Self.collator().compare("\u{1111}\u{1171}\u{11B6}", "\u{D4DB}") == 0)
  }

  @Test(arguments: [
    (CollatorSensitivity.base, ["Aa", "aA", "áÁ", "Aã"]),
    (.accent, ["Aa", "aA"]),
    (.case, ["Aa", "Aã"]),
    (.variant, ["Aa"]),
  ])
  func sensitivityDecidesWhatIsEqual(sensitivity: CollatorSensitivity, expected: [String]) {
    let input = ["Aa", "bA", "E", "b", "aA", "fC", "áÁ", "Aã"]
    let collator = Self.collator(usage: .search, sensitivity: sensitivity)
    #expect(input.filter { collator.compare($0, "Aa") == 0 } == expected)
  }

  @Test func numericComparesDigitsAsNumbers() {
    #expect(Self.collator().compare("2", "10") == 1)
    #expect(Self.collator(numeric: true).compare("2", "10") == -1)
  }

  @Test func caseFirstUpperPutsCapitalsFirst() {
    #expect(Self.collator(caseFirst: .upper).compare("a", "A") == 1)
    #expect(Self.collator(caseFirst: .lower).compare("a", "A") == -1)
  }

  @Test func ignorePunctuationSkipsSpacesAndPunctuation() {
    #expect(Self.collator().compare("", " ") == -1)
    #expect(Self.collator(ignorePunctuation: true).compare("", " ") == 0)
    #expect(Self.collator(ignorePunctuation: true).compare("", "*") == 0)
    #expect(Self.collator(ignorePunctuation: true).compare("a-c", "ab") == 1)
  }

  @Test func germanSearchSortsAUmlautAfterAE() {
    #expect(Self.collator("de").compare("\u{C4}", "AE") == -1)
    #expect(Self.collator("de", usage: .search).compare("\u{C4}", "AE") == 1)
  }

  @Test func swedishSortsOUmlautAfterZ() {
    #expect(Self.collator("sv").compare("\u{F6}", "z") == 1)
    #expect(Self.collator("de").compare("\u{F6}", "z") == -1)
  }

  @Test(arguments: [
    ("en", "co", [nil, "emoji", "eor"]),
    ("en", "kf", ["false", "lower", "upper"]),
    ("da", "kf", ["upper", "false", "lower"]),
    ("en", "kn", ["false", "true"]),
  ])
  func localeData(locale: String, key: String, expected: [String?]) {
    #expect(Collator.localeData(locale: locale, key: key) == expected)
  }

  @Test func thaiIgnoresPunctuationByDefault() {
    #expect(Collator.ignoresPunctuationByDefault(locale: "th"))
    #expect(!Collator.ignoresPunctuationByDefault(locale: "en"))
  }
}
