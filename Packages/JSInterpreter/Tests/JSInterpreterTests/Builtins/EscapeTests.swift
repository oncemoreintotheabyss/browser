import Testing

/// Annex B's escape and unescape (ECMA-262 section B.2.1).
@Suite struct EscapeTests {
  @Test(arguments: [
    ("escape('a b@*_+-./')", "a%20b@*_+-./"),
    ("escape('\\u00e9\\u20ac')", "%E9%u20AC"),
    ("escape('\\ud83d')", "%uD83D"),
  ])
  func escape(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }

  @Test(arguments: [
    ("unescape('%41%u20AC%e9')", "A\u{20AC}\u{E9}"),
    ("unescape('%u20A%4%zz%')", "%u20A%4%zz%"),
    ("unescape('%u004')", "%u004"),
  ])
  func unescape(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }
}
