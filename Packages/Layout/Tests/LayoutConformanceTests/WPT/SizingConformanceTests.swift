import Testing

/// web-platform-tests `css/css-sizing`: every page there that checks its layout with
/// `check-layout-th.js`, under a ratchet (`CheckLayoutRatchet`), with its expected failures in
/// `Tests/ExpectedFailures/wpt/css/css-sizing.txt`. The directory's other test files are counted
/// in the same record as not run yet, reftests among them, since RenderPage does not run this
/// directory; `parsing` and `stretch/parsing.html` are left out, as Style reports them in its row
/// of the same name.
struct SizingConformanceTests {
  static let ratchet = CheckLayoutRatchet(
    name: "wpt css-sizing",
    path: "css/css-sizing",
    spec: "css-sizing-3",
    countsTheRest: true,
    foldersLeftOut: ["parsing/", "stretch/parsing.html"]
  )

  @Test func checkLayoutPagesMatchExpectedFailures() async throws {
    try await Self.ratchet.run()
  }
}
