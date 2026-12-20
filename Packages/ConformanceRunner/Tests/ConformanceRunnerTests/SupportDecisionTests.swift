import Foundation
import Testing

@testable import ConformanceRunner

struct SupportDecisionTests {
  func ratchet(decisions: String = "SupportDecisions") -> Ratchet {
    Ratchet(
      row: SampleCase.row, folders: Fixtures.packageFolders(decisions: decisions),
      environment: .init())
  }

  @Test func readsTheDecisionsOfARow() throws {
    let folders = Fixtures.packageFolders(decisions: "SupportDecisions")
    let decisions = try SupportDecisionList(file: folders.supportDecisionList(for: SampleCase.row))
      .read()
    #expect(decisions.map(\.id) == ["a (2)", "c"])
    #expect(decisions.map(\.isSupported) == [false, true])
    #expect(decisions.first?.decision == "https://example.com/sample/issues/2")
  }

  @Test func aRowWithoutAFileHasNoDecisions() throws {
    let folders = Fixtures.packageFolders()
    let list = SupportDecisionList(file: folders.supportDecisionList(for: SampleCase.row))
    #expect(try list.read() == [])
  }

  @Test func aCaseDecidedAgainstIsSkippedWithItsDecisionAndNotRun() async throws {
    let ratchet = ratchet()
    var ran: [String] = []
    let results = try await ratchet.run(SampleCase.adapter(ratchet.folders)) { testCase in
      ran.append(testCase.id)
      return RatchetTests.uppercase(testCase)
    }
    let decision = "https://example.com/sample/issues/2"
    #expect(results.first { $0.id == "a (2)" }?.outcome == .skip(.notSupported(decision: decision)))
    #expect(!ran.contains("a (2)"))
    let record = try #require(try RatchetTests().records(in: ratchet.folders.results).first)
    #expect(record.skipped == 1)
    #expect(record.passing == 2)
  }

  @Test func aCaseSupportedAheadOfItsStandardRunsAsAnyOther() async throws {
    let ratchet = ratchet()
    let results = try await ratchet.run(SampleCase.adapter(ratchet.folders), RatchetTests.uppercase)
    #expect(results.first { $0.id == "c" }?.outcome == .pass)
  }

  @Test func resultsFoundSomeOtherWayAreSkippedTheSameWay() async throws {
    let ratchet = ratchet()
    let results = ["a", "b", "c", "a (2)"].map { id in
      CaseResult(id: id, outcome: id == "b" ? .fail(expected: "B", actual: "b") : .pass)
    }
    try ratchet.check(results)
    let record = try #require(try RatchetTests().records(in: ratchet.folders.results).first)
    #expect(record.skipped == 1)
    #expect(record.passing == 2)
  }

  @Test func aDecisionThatNamesNoCaseIsAProblem() async throws {
    let ratchet = ratchet()
    let adapter = JSONDataFile<SampleCase>(file: ratchet.upstream) {
      $0.input == "c" ? "d" : $0.input
    }
    try await withKnownIssue {
      try await ratchet.run(adapter, RatchetTests.uppercase)
    } matching: { issue in
      issue.comments.contains { $0.rawValue.contains("A support decision names no case: c") }
    }
  }
}
