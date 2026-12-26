import Testing

/// web-platform-tests `css/css-align`: every page there that checks its layout with
/// `check-layout-th.js`, under a ratchet (`CheckLayoutRatchet`), with its expected failures in
/// `Tests/ExpectedFailures/wpt/css/css-align.txt`. The directory's other test files are counted
/// in the same record as not run yet, reftests among them, since RenderPage does not run this
/// directory; `parsing` is left out, as Style reports it in its row of the same name.
struct AlignConformanceTests {
  static let ratchet = CheckLayoutRatchet(
    name: "wpt css-align",
    path: "css/css-align",
    spec: "css-align-3",
    countsTheRest: true,
    foldersLeftOut: ["parsing/"]
  )

  @Test func checkLayoutPagesMatchExpectedFailures() async throws {
    try await Self.ratchet.run()
  }
}
