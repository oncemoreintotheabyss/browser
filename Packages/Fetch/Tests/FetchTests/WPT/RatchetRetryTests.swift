import Testing

/// A page that fails a subtest unexpectedly is run once more before the ratchet fails (#2014).
@Suite struct RatchetRetryTests {
  static let ratchet = Ratchet(upstreamPath: "wpt/fetch/not-a-file.any.js", isReported: false)

  @Test func anUnexpectedFailureThatPassesWhenRunAgainPasses() async throws {
    try await Self.ratchet.check(
      [(name: "a subtest", passed: false)],
      retryingWith: { [(name: "a subtest", passed: true)] })
  }

  /// The harness case is only there when the harness fails, so a page whose harness completes
  /// when run again has no case to pass it (#2803).
  @MainActor
  @Test func aHarnessFailureThatCompletesWhenRunAgainPasses() async throws {
    try await Self.ratchet.check(
      [(name: "a subtest", passed: true), (name: "(harness)", passed: false)],
      retryingWith: { WPTPageRun.withHarnessCase([(name: "a subtest", passed: true)]) })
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
