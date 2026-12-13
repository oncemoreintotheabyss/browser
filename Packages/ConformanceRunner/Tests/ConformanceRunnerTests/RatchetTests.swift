import Foundation
import Testing

@testable import ConformanceRunner

struct RatchetTests {
  struct Thrown: Error {}

  /// Uppercases the input, except that it gets `b` wrong, as the fixture's list expects.
  static func uppercase(_ testCase: TestCase<SampleCase>) -> Outcome {
    let actual = testCase.input.input == "b" ? "b" : testCase.input.input.uppercased()
    return .comparing(expected: testCase.input.output, actual: actual)
  }

  func records(in folder: URL) throws -> [ResultRecord] {
    try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)
      .map { try JSONDecoder().decode(ResultRecord.self, from: Data(contentsOf: $0)) }
  }

  @Test func runsEveryCaseAndWritesTheRecord() async throws {
    let folders = Fixtures.packageFolders()
    let ratchet = Ratchet(row: SampleCase.row, folders: folders, environment: .init())
    let results = try await ratchet.run(SampleCase.adapter(folders), Self.uppercase)
    #expect(results.map(\.outcome.isFailure) == [false, true, false, false])
    let record = try #require(try records(in: folders.results).first)
    #expect(record.passing == 3)
    #expect(record.total == 4)
    #expect(record.expectedFailures == 1)
    #expect(record.revision == "0123abc")
    #expect(record.package == "Sample")
  }

  @Test func aBodyThatThrowsIsAnError() async throws {
    let folders = Fixtures.packageFolders()
    let ratchet = Ratchet(row: SampleCase.row, folders: folders, environment: .init())
    await withKnownIssue {
      try await ratchet.run(SampleCase.adapter(folders)) { testCase in
        if testCase.id == "c" { throw Thrown() }
        return Self.uppercase(testCase)
      }
    }
    #expect(try records(in: folders.results).first?.errors == 1)
  }

  @Test func aMissingFileIsOneError() async throws {
    let folders = Fixtures.packageFolders()
    let row = ReportRow(name: "sample data", area: .text, suite: "sample", path: "missing.json")
    let ratchet = Ratchet(row: row, folders: folders, environment: .init())
    let adapter = JSONDataFile<SampleCase>(file: ratchet.upstream) { $0.input }
    await withKnownIssue {
      let results = try await ratchet.run(adapter) { _ in .pass }
      #expect(results.map(\.id) == ["missing.json"])
      #expect(results.first?.outcome.isFailure == true)
    }
  }

  @Test func recordingRewritesTheList() async throws {
    let list = Fixtures.temporaryFolder()
    var folders = Fixtures.packageFolders()
    folders.expectedFailures = list
    let ratchet = Ratchet(
      row: SampleCase.row, folders: folders, environment: .init(mode: .record))
    try await ratchet.run(SampleCase.adapter(folders)) { testCase in
      testCase.id == "c" ? .error("threw") : .pass
    }
    let written = try String(
      contentsOf: folders.expectedFailureList(for: SampleCase.row), encoding: .utf8)
    #expect(written == "c\n")
  }

  @Test func tighteningDropsTheCasesThatPass() async throws {
    let list = Fixtures.temporaryFolder()
    var folders = Fixtures.packageFolders()
    folders.expectedFailures = list
    let file = folders.expectedFailureList(for: SampleCase.row)
    try ExpectedFailureList(file: file).write(["a", "b"])
    let ratchet = Ratchet(
      row: SampleCase.row, folders: folders, environment: .init(mode: .tighten))
    try await ratchet.run(SampleCase.adapter(folders), Self.uppercase)
    #expect(try ExpectedFailureList(file: file).read() == ["b"])
  }

  @Test func aRowAnotherPackageReportsIsCheckedWithoutARecord() async throws {
    let folders = Fixtures.packageFolders()
    var ratchet = Ratchet(row: SampleCase.row, folders: folders, environment: .init())
    ratchet.isReported = false
    try await ratchet.run(SampleCase.adapter(folders), Self.uppercase)
    #expect(!FileManager.default.fileExists(atPath: folders.results.path(percentEncoded: false)))
  }

  @Test func readsTheSwitchesFromTheEnvironment() {
    let environment = RatchetEnvironment(variables: [
      "CI": "true", "CONFORMANCE_RATCHET": "tighten", "CONFORMANCE_VERBOSE": "0",
    ])
    #expect(environment.mode == .tighten)
    #expect(environment.isStrict)
    #expect(!environment.isVerbose)
    #expect(RatchetEnvironment(variables: ["CI": "false"]).isStrict == false)
  }
}
