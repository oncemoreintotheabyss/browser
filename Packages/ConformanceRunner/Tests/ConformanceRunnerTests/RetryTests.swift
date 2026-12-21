import Foundation
import Testing

@testable import ConformanceRunner

/// A case that fails without being listed is tried once more before it fails the run, so that
/// a flake under load does not fail it; a case that fails both times still does.
struct RetryTests {
  func ratchet() -> (Ratchet, PackageFolders) {
    let folders = Fixtures.packageFolders()
    return (Ratchet(row: SampleCase.row, folders: folders, environment: .init()), folders)
  }

  @Test func anUnexpectedFailureThatPassesWhenRunAgainPasses() async throws {
    let (ratchet, folders) = ratchet()
    var triesOfA = 0
    let results = try await ratchet.run(SampleCase.adapter(folders)) { testCase in
      if testCase.id == "a" {
        triesOfA += 1
        if triesOfA == 1 { return .error("timed out") }
      }
      return RatchetTests.uppercase(testCase)
    }
    #expect(triesOfA == 2)
    #expect(results.first { $0.id == "a" }?.outcome == .pass)
  }

  @Test func anUnexpectedFailureThatFailsAgainFails() async throws {
    let (ratchet, folders) = ratchet()
    var triesOfA = 0
    await withKnownIssue {
      try await ratchet.run(SampleCase.adapter(folders)) { testCase in
        if testCase.id == "a" {
          triesOfA += 1
          return .error("broken")
        }
        return RatchetTests.uppercase(testCase)
      }
    }
    #expect(triesOfA == 2)
  }

  @Test func anExpectedFailureIsNotRunAgain() async throws {
    let (ratchet, folders) = ratchet()
    var triesOfB = 0
    try await ratchet.run(SampleCase.adapter(folders)) { testCase in
      if testCase.id == "b" { triesOfB += 1 }
      return RatchetTests.uppercase(testCase)
    }
    #expect(triesOfB == 1)
  }

  @Test func checkedResultsAreTakenAgainFromTheRerun() async throws {
    let (ratchet, _) = ratchet()
    let first = [
      CaseResult(id: "a", outcome: .error("timed out")),
      CaseResult(id: "b", outcome: .fail(expected: "B", actual: "b")),
      CaseResult(id: "c", outcome: .pass),
      CaseResult(id: "d", outcome: .pass),
    ]
    var reruns = 0
    try await ratchet.check(first) {
      reruns += 1
      return first.map { $0.id == "a" ? CaseResult(id: "a", outcome: .pass) : $0 }
    }
    #expect(reruns == 1)
  }

  @Test func checkedResultsWithNoUnexpectedFailureAreNotRunAgain() async throws {
    let (ratchet, _) = ratchet()
    let first = [
      CaseResult(id: "a", outcome: .pass),
      CaseResult(id: "b", outcome: .fail(expected: "B", actual: "b")),
      CaseResult(id: "c", outcome: .pass),
      CaseResult(id: "d", outcome: .pass),
    ]
    var reruns = 0
    try await ratchet.check(first) {
      reruns += 1
      return first
    }
    #expect(reruns == 0)
  }
}
