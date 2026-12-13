import ConformanceRunner
import Testing

struct OutcomeTests {
  @Test func comparingEqualValuesPasses() {
    #expect(Outcome.comparing(expected: "a", actual: "a") == .pass)
  }

  @Test func comparingDifferentValuesFailsWithBoth() {
    #expect(Outcome.comparing(expected: 1, actual: 2) == .fail(expected: "1", actual: "2"))
  }

  @Test func onlyPassFailAndErrorCountAsRun() {
    #expect(Outcome.pass.isRun)
    #expect(Outcome.fail(expected: "a", actual: "b").isRun)
    #expect(Outcome.error("crashed").isRun)
    #expect(!Outcome.skip(.needsScripting).isRun)
  }

  @Test func failAndErrorAreFailures() {
    #expect(!Outcome.pass.isFailure)
    #expect(Outcome.fail(expected: "a", actual: "b").isFailure)
    #expect(Outcome.error("crashed").isFailure)
    #expect(!Outcome.skip(.needsScripting).isFailure)
  }

  @Test func skipReasonsReadAsText() {
    #expect(SkipReason.needsScripting.description == "needs scripting")
    #expect(SkipReason.needsTestServer.description == "needs a test server")
    #expect(SkipReason.needsFeature("the DOM").description == "needs the DOM")
    #expect(SkipReason.other("tentative").description == "tentative")
    #expect(
      SkipReason.notSupported(decision: "issue 1352").description
        == "not supported, as decided in issue 1352")
  }

  @Test func aSkipReasonWithNoTextIsNotGiven() {
    #expect(SkipReason.needsScripting.isGiven)
    #expect(!SkipReason.other("").isGiven)
    #expect(!SkipReason.needsFeature(" ").isGiven)
    #expect(!SkipReason.notSupported(decision: "").isGiven)
  }
}
