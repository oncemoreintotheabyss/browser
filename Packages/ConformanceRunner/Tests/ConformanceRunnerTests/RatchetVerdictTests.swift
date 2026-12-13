import Testing

@testable import ConformanceRunner

struct RatchetVerdictTests {
  @Test func aFailureOrErrorNotListedIsUnexpected() {
    let verdict = RatchetVerdict(
      results: [
        CaseResult(id: "a", outcome: .fail(expected: "1", actual: "2")),
        CaseResult(id: "b", outcome: .error("threw")),
        CaseResult(id: "c", outcome: .error("threw")),
      ],
      listed: ["c"], isStrict: false)
    #expect(
      verdict.unexpectedFailures == [
        "Unexpected failure: a: expected 1, got 2", "Unexpected failure: b: error: threw",
      ])
    #expect(verdict.staleEntries.isEmpty)
  }

  @Test func aListedCaseThatPassesIsSkippedOrIsGoneIsStale() {
    let verdict = RatchetVerdict(
      results: [
        CaseResult(id: "a", outcome: .pass),
        CaseResult(id: "b", outcome: .skip(.needsScripting)),
      ],
      listed: ["a", "b", "c"], isStrict: false)
    #expect(
      verdict.staleEntries == [
        "Listed as failing, and passes: a", "Listed as failing, and not run: b",
        "Listed as failing, and names no case: c",
      ])
  }

  @Test func anIDUsedTwiceIsAProblem() {
    let verdict = RatchetVerdict(
      results: [CaseResult(id: "a", outcome: .pass), CaseResult(id: "a", outcome: .pass)],
      listed: [], isStrict: false)
    #expect(verdict.otherProblems == ["Two cases have the ID a"])
  }

  @Test func aSkipWithoutAReasonWarnsLocallyAndIsAProblemInCI() {
    let results = [CaseResult(id: "a", outcome: .skip(.other("")))]
    let local = RatchetVerdict(results: results, listed: [], isStrict: false)
    let strict = RatchetVerdict(results: results, listed: [], isStrict: true)
    #expect(local.warnings == ["Skipped without a reason: a"])
    #expect(local.otherProblems.isEmpty)
    #expect(strict.otherProblems == ["Skipped without a reason: a"])
  }

  @Test func recordingAndTighteningLeaveOutWhatTheyRewrite() {
    let verdict = RatchetVerdict(
      results: [
        CaseResult(id: "a", outcome: .pass), CaseResult(id: "b", outcome: .error("threw")),
      ],
      listed: ["a"], isStrict: false)
    #expect(verdict.problems(in: .check).count == 2)
    #expect(verdict.problems(in: .tighten) == ["Unexpected failure: b: error: threw"])
    #expect(verdict.problems(in: .record).isEmpty)
  }
}
