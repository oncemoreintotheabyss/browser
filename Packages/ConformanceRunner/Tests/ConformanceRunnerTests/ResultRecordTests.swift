import Foundation
import Testing

@testable import ConformanceRunner

struct ResultRecordTests {
  let row = ReportRow(name: "sample data", area: .text, suite: "sample", path: "data/cases.json")

  let results = [
    CaseResult(id: "a", outcome: .pass),
    CaseResult(id: "b", outcome: .fail(expected: "1", actual: "2")),
    CaseResult(id: "c", outcome: .error("threw")),
    CaseResult(id: "d", outcome: .skip(.needsScripting)),
    CaseResult(id: "e", outcome: .skip(.needsScripting)),
    CaseResult(id: "f", outcome: .pass),
  ]

  @Test func countsRunCasesAsTheTotalAndSkipsTowardTheUpstreamTotal() {
    let record = ResultRecord(
      row: row, tally: Tally(results), expectedFailures: 2, package: "Sample", revision: "0123abc")
    #expect(record.passing == 2)
    #expect(record.errors == 1)
    #expect(record.total == 4)
    #expect(record.skipped == 2)
    #expect(record.skipReasons == ["needs scripting": 2])
    #expect(record.upstreamTotal == 6)
  }

  @Test func namesItsFileAsTheTemplateDoes() {
    let record = ResultRecord(
      row: ReportRow(name: "wpt url", area: .urlAndEncoding, suite: "wpt", path: "url/a+b.json"),
      tally: Tally([]), expectedFailures: 0, package: "WebURL", revision: "1")
    #expect(record.fileName.hasPrefix("wpt-url-url-a-b-json-"))
    #expect(record.fileName.count == "wpt-url-url-a-b-json-".count + 16)
  }

  @Test func writesTheFieldsTheReportReads() throws {
    let folder = Fixtures.temporaryFolder()
    let record = ResultRecord(
      row: row, tally: Tally(results), expectedFailures: 2, package: "Sample", revision: "0123abc")
    try record.write(to: folder)
    let files = try FileManager.default.contentsOfDirectory(
      at: folder, includingPropertiesForKeys: nil)
    #expect(files.count == 1)
    let fields =
      try JSONSerialization.jsonObject(with: Data(contentsOf: files[0])) as? [String: Any]
    #expect(
      Set(fields?.keys.map { $0 } ?? []) == [
        "area", "errata", "errors", "expectedFailures", "name", "package", "passing", "path",
        "revision",
        "skipReasons", "skipped", "suite", "total", "upstreamTotal",
      ])
    #expect(fields?["area"] as? String == "Text")
  }

  @Test func writesTheRowsSpecWhenItNamesOne() throws {
    let folder = Fixtures.temporaryFolder()
    var specRow = row
    specRow.spec = "encoding"
    let record = ResultRecord(
      row: specRow, tally: Tally(results), expectedFailures: 2, package: "Sample",
      revision: "0123abc")
    try record.write(to: folder)
    let files = try FileManager.default.contentsOfDirectory(
      at: folder, includingPropertiesForKeys: nil)
    let fields =
      try JSONSerialization.jsonObject(with: Data(contentsOf: files[0])) as? [String: Any]
    #expect(fields?["spec"] as? String == "encoding")
  }

  @Test func readsTheRevisionFromTheSuiteLink() throws {
    #expect(try Fixtures.packageFolders().revision(ofSuite: "sample") == "0123abc")
  }
}
