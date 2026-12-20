import Foundation
import Testing

@testable import ConformanceRunner

struct CaseStandingTests {
  @Test(arguments: [
    ("css/css-flexbox/gap-001.tentative.html", CaseStanding.tentative),
    ("html/semantics/tentative/popover.html", .tentative),
    ("fetch/api/basic/request.any.js", nil),
    ("css/tentative-looking-name.html", nil),
  ])
  func readsAWebPlatformTestsPath(path: String, standing: CaseStanding?) {
    #expect(CaseStanding(webPlatformTestPath: path) == standing)
  }

  @Test func aRowsStandingIsEveryCasesThatGivesNone() throws {
    let folders = Fixtures.packageFolders()
    var row = SampleCase.row
    row.standing = .tentative
    let results = [
      CaseResult(id: "a", outcome: .pass),
      CaseResult(id: "b", outcome: .fail(expected: "B", actual: "b")),
      CaseResult(id: "c", outcome: .pass, standing: .proposal),
      CaseResult(id: "a (2)", outcome: .pass),
    ]
    try Ratchet(row: row, folders: folders, environment: .init()).check(results)
    let record = try #require(try RatchetTests().records(in: folders.results).first)
    let tentative = StandingCounts(passing: 2, total: 3, upstreamTotal: 3)
    #expect(record.standings?["tentative"] == tentative)
    #expect(record.standings?["proposal"] == StandingCounts(passing: 1, total: 1, upstreamTotal: 1))
  }

  @Test func countsEachStandingApartInTheRecord() async throws {
    let folders = Fixtures.packageFolders()
    let ratchet = Ratchet(row: SampleCase.row, folders: folders, environment: .init())
    let adapter = StandingAdapter(base: SampleCase.adapter(folders)) { id in
      id.hasPrefix("a") ? .proposal : nil
    }
    try await ratchet.run(adapter, RatchetTests.uppercase)
    let record = try #require(try RatchetTests().records(in: folders.results).first)
    #expect(record.standings?["proposal"] == StandingCounts(passing: 2, total: 2, upstreamTotal: 2))
    #expect(record.standings?["tentative"] == nil)
  }

  @Test func aRowWithNoStandingsWritesNone() async throws {
    let folders = Fixtures.packageFolders()
    let ratchet = Ratchet(row: SampleCase.row, folders: folders, environment: .init())
    try await ratchet.run(SampleCase.adapter(folders), RatchetTests.uppercase)
    let record = try #require(try RatchetTests().records(in: folders.results).first)
    #expect(record.standings == nil)
  }

  @Test func skippedCasesCountTowardTheStandingsUpstreamTotalOnly() throws {
    let folders = Fixtures.packageFolders()
    let results = [
      CaseResult(id: "a", outcome: .pass),
      CaseResult(id: "b", outcome: .fail(expected: "B", actual: "b")),
      CaseResult(id: "c", outcome: .pass, standing: .tentative),
      CaseResult(id: "a (2)", outcome: .skip(.needsScripting), standing: .tentative),
    ]
    try Ratchet(row: SampleCase.row, folders: folders, environment: .init()).check(results)
    let record = try #require(try RatchetTests().records(in: folders.results).first)
    let tentative = StandingCounts(passing: 1, total: 1, upstreamTotal: 2)
    #expect(record.standings?["tentative"] == tentative)
  }

  @Test func aSkipForADecisionKeepsItsStanding() {
    let decided = DecidedResults(
      [CaseResult(id: "a", outcome: .pass, standing: .proposal)],
      decisions: [SupportDecision(id: "a", isSupported: false, decision: "issue 1")])
    #expect(decided.results.first?.standing == .proposal)
  }
}

/// The sample cases, each with the standing `standing` gives its ID.
struct StandingAdapter: SuiteAdapter {
  var base: JSONDataFile<SampleCase>
  var standing: (String) -> CaseStanding?

  func cases() throws -> [TestCase<SampleCase>] {
    try base.cases().map { testCase in
      TestCase(id: testCase.id, input: testCase.input, standing: standing(testCase.id))
    }
  }
}
