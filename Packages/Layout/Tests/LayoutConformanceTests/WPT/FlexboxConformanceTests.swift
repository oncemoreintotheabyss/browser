import Testing

/// web-platform-tests `css/css-flexbox`: every page there that checks its layout with
/// `check-layout-th.js`, under a ratchet (`CheckLayoutRatchet`), with its expected failures in
/// `Tests/ExpectedFailures/wpt/css/css-flexbox.txt`.
struct FlexboxConformanceTests {
  static let ratchet = CheckLayoutRatchet(
    name: "wpt css-flexbox", path: "css/css-flexbox", spec: "css-flexbox-1")

  @Test func checkLayoutPagesMatchExpectedFailures() async throws {
    try await Self.ratchet.run()
  }
}
