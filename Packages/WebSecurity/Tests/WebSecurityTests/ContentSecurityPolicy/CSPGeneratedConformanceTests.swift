import Testing

/// web-platform-tests' generated `content-security-policy/gen/` files, all of whose scenarios
/// run in the top-level document, read as data (`GeneratedTestFile`) and run through
/// `CSPGeneratedFetch` with the file's policy. `generic/test-case.sub.js` makes two subtests of
/// each scenario: whether the request was blocked, and that exactly one
/// `securitypolicyviolation` event fired when it was and none when it was not, which the
/// violations the checks return stand in for. Each file is reported under its own path.
@Suite struct CSPGeneratedConformanceTests {
  static let paths: [String] =
    (try? GeneratedTestFile.topLevelPaths(in: "content-security-policy")) ?? []

  @Test func findsTheGeneratedFiles() {
    #expect(Self.paths.count == 260)
  }

  @Test(arguments: paths)
  func runsAGeneratedFile(path: String) throws {
    let file = try GeneratedTestFile(path: path)
    var outcomes: [Outcome] = []
    for scenario in file.scenarios {
      let fetch = CSPGeneratedFetch(
        policy: file.policy, isPolicyInMeta: file.isPolicyInMeta,
        sourceScheme: scenario.sourceScheme)
      let outcome = fetch.fetch(
        scenario.subresource, origin: scenario.origin, redirection: scenario.redirection)
      let isBlocked = scenario.expectation == "blocked"
      outcomes.append(
        Outcome(name: scenario.description, passed: outcome?.isBlocked == isBlocked))
      outcomes.append(
        Outcome(
          name: scenario.description + ": securitypolicyviolation",
          passed: outcome?.violationCount == (isBlocked ? 1 : 0)))
    }
    #expect(outcomes.isEmpty == false)
    try Ratchet(name: "wpt content-security-policy", suite: "wpt", path: path, runsWholeFile: true)
      .check(outcomes)
  }
}
