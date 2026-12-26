import Testing

/// web-platform-tests `css/css-grid`: every page there that checks its layout with
/// `check-layout-th.js`, under a ratchet (`CheckLayoutRatchet`), with its expected failures in
/// `Tests/ExpectedFailures/wpt/css/css-grid.txt`.
struct GridConformanceTests {
  static let ratchet = CheckLayoutRatchet(
    name: "wpt css-grid", path: "css/css-grid", spec: "css-grid-2")

  @Test func checkLayoutPagesMatchExpectedFailures() async throws {
    try await Self.ratchet.run()
  }
}
