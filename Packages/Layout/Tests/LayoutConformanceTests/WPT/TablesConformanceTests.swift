import Testing

/// web-platform-tests `css/css-tables`: every page there that checks its layout with
/// `check-layout-th.js`, under a ratchet (`CheckLayoutRatchet`), with its expected failures in
/// `Tests/ExpectedFailures/wpt/css/css-tables.txt`. The directory's other test files are counted
/// in the same record as not run yet, reftests among them, since RenderPage does not run this
/// directory; `parsing` stays in that count, as Style does not run it.
struct TablesConformanceTests {
  static let ratchet = CheckLayoutRatchet(
    name: "wpt css-tables",
    path: "css/css-tables",
    spec: "css-tables-3",
    countsTheRest: true
  )

  @Test func checkLayoutPagesMatchExpectedFailures() async throws {
    try await Self.ratchet.run()
  }
}
