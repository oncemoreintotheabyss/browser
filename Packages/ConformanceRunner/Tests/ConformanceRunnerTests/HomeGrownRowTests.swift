import Foundation
import Testing

@testable import ConformanceRunner

struct HomeGrownRowTests {
  let row = ReportRow(
    name: "home-grown infra", area: .text, suite: "infra", path: "json/cases.json",
    isHomeGrown: true)

  @Test func infraHasAnAreaOfItsOwn() {
    #expect(ReportRow.Area.infra.rawValue == "Infra")
  }

  @Test func aRowIsUpstreamUnlessMarked() {
    #expect(!SampleCase.row.isHomeGrown)
    #expect(row.isHomeGrown)
  }

  @Test func itsTestsAreInThePackagesFixtures() {
    let folders = PackageFolders(package: URL(filePath: "/Packages/Sample"))
    #expect(
      folders.upstream(row).path(percentEncoded: false)
        == "/Packages/Sample/Tests/Fixtures/infra/json/cases.json")
    #expect(
      folders.upstream(SampleCase.row).path(percentEncoded: false)
        == "/Packages/Sample/Suites/sample/data/cases.json")
  }

  @Test func itsRecordIsMarkedAndHasNoRevision() throws {
    let results = Fixtures.temporaryFolder()
    let ratchet = Ratchet(
      row: row, folders: Fixtures.packageFolders(results: results),
      environment: RatchetEnvironment(mode: .check, isStrict: false, isVerbose: false))
    try ratchet.check([CaseResult(id: "a", outcome: .pass)])
    let files = try FileManager.default.contentsOfDirectory(
      at: results, includingPropertiesForKeys: nil)
    let fields =
      try JSONSerialization.jsonObject(with: Data(contentsOf: files[0])) as? [String: Any]
    #expect(fields?["homeGrown"] as? Bool == true)
    #expect(fields?["revision"] as? String == "home-grown")
  }

  @Test func anUpstreamRecordLeavesTheMarkOut() throws {
    let folder = Fixtures.temporaryFolder()
    let record = ResultRecord(
      row: SampleCase.row, tally: Tally([]), expectedFailures: 0, package: "Sample",
      revision: "0123abc")
    try record.write(to: folder)
    let files = try FileManager.default.contentsOfDirectory(
      at: folder, includingPropertiesForKeys: nil)
    let fields =
      try JSONSerialization.jsonObject(with: Data(contentsOf: files[0])) as? [String: Any]
    #expect(fields?["homeGrown"] == nil)
  }
}
