import Testing

/// A page that fails a subtest unexpectedly is run once more before the ratchet fails (#2014).
@Suite struct RatchetRetryTests {
  static let ratchet = Ratchet(upstreamPath: "wpt/fetch/not-a-file.any.js", isReported: false)

  @Test func anUnexpectedFailureThatPassesWhenRunAgainPasses() async throws {
    try await Self.ratchet.check(
      [(name: "a subtest", passed: false)],
      retryingWith: { [(name: "a subtest", passed: true)] })
  }

  /// The harness case is only there when the harness fails, so a page whose harness fails
  /// unexpectedly is run again, and a second run whose harness completes is taken whole: no
  /// harness case is added, and the page's total stays as it is (#2803, #2832).
  @MainActor
  @Test func aHarnessFailureThatCompletesWhenRunAgainTakesTheSecondRun() async throws {
    let first = [(name: "a subtest", passed: false), (name: "(harness)", passed: false)]
    let settled = try await WPTPageRun.harnessSettled(
      first, listsHarness: false, rerun: { [(name: "a subtest", passed: true)] })
    #expect(settled.map(\.name) == ["a subtest"])
    #expect(settled.map(\.passed) == [true])
  }

  @MainActor
  @Test func aHarnessFailureIsKeptWhenListedOrWhenItFailsAgain() async throws {
    let first = [(name: "a subtest", passed: true), (name: "(harness)", passed: false)]
    let listed = try await WPTPageRun.harnessSettled(
      first, listsHarness: true,
      rerun: {
        Issue.record("ran again")
        return []
      })
    #expect(listed.map(\.name) == ["a subtest", "(harness)"])
    let failedAgain = try await WPTPageRun.harnessSettled(
      first, listsHarness: false, rerun: { [(name: "(harness)", passed: false)] })
    #expect(failedAgain.map(\.name) == ["a subtest", "(harness)"])
  }

  @Test func aPassIsNotRunAgain() async throws {
    try await Self.ratchet.check(
      [(name: "a subtest", passed: true)],
      retryingWith: {
        Issue.record("ran again")
        return []
      })
  }
}
