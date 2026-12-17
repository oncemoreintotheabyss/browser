import Foundation
import Testing

@testable import ConformanceRunner

/// A row's results are committed beside its expected-failure list: every run writes them, and
/// a check fails when they changed, so the committed ones stay current.
struct CommittedResultsTests {
  func ratchet(_ folders: PackageFolders, _ environment: RatchetEnvironment) -> Ratchet {
    Ratchet(row: SampleCase.row, folders: folders, environment: environment)
  }

  func committed(in folder: URL) throws -> Data {
    let files = try FileManager.default.contentsOfDirectory(
      at: folder, includingPropertiesForKeys: nil)
    return try Data(contentsOf: try #require(files.first))
  }

  static func skippingA(_ testCase: TestCase<SampleCase>) -> Outcome {
    testCase.id == "a" ? .skip(.needsScripting) : RatchetTests.uppercase(testCase)
  }

  @Test func aCheckWithTheSameResultsPasses() async throws {
    let folders = Fixtures.packageFolders()
    for _ in 1...2 {
      try await ratchet(folders, .init()).run(SampleCase.adapter(folders), RatchetTests.uppercase)
    }
  }

  @Test func aCheckWritesResultsNoneWereCommittedFor() async throws {
    let folders = Fixtures.packageFolders()
    try await ratchet(folders, .init()).run(SampleCase.adapter(folders), RatchetTests.uppercase)
    #expect(try !committed(in: folders.results).isEmpty)
  }

  @Test func aStrictCheckFailsWhenNoneWereCommitted() async throws {
    let folders = Fixtures.packageFolders()
    try await withKnownIssue {
      try await ratchet(folders, .init(isStrict: true)).run(
        SampleCase.adapter(folders), RatchetTests.uppercase)
    } matching: { issue in
      issue.comments.contains { $0.rawValue.contains("no results committed") }
    }
  }

  @Test func aCheckWhoseResultsChangedFailsAndUpdatesThem() async throws {
    let folders = Fixtures.packageFolders()
    try await ratchet(folders, .init()).run(SampleCase.adapter(folders), RatchetTests.uppercase)
    let before = try committed(in: folders.results)
    try await withKnownIssue {
      try await ratchet(folders, .init()).run(SampleCase.adapter(folders), Self.skippingA)
    } matching: { issue in
      issue.comments.contains { $0.rawValue.contains("its results changed") }
    }
    #expect(try committed(in: folders.results) != before)
  }

  @Test func tighteningRewritesTheResultsWithoutAProblem() async throws {
    let folders = Fixtures.packageFolders()
    try await ratchet(folders, .init()).run(SampleCase.adapter(folders), RatchetTests.uppercase)
    var lists = folders
    lists.expectedFailures = Fixtures.temporaryFolder()
    try ExpectedFailureList(file: lists.expectedFailureList(for: SampleCase.row)).write(["b"])
    try await ratchet(lists, .init(mode: .tighten)).run(
      SampleCase.adapter(lists), Self.skippingA)
  }

  /// So the check after tightening finds the results it wrote unchanged.
  @Test func tighteningCountsTheListItLeaves() async throws {
    var folders = Fixtures.packageFolders()
    folders.expectedFailures = Fixtures.temporaryFolder()
    try ExpectedFailureList(file: folders.expectedFailureList(for: SampleCase.row)).write([
      "a", "b",
    ])
    try await ratchet(folders, .init(mode: .tighten)).run(
      SampleCase.adapter(folders), RatchetTests.uppercase)
    try await ratchet(folders, .init()).run(SampleCase.adapter(folders), RatchetTests.uppercase)
  }

  @Test func theResultsAreBesideTheExpectedFailures() {
    let folders = PackageFolders(package: URL(filePath: "/Packages/Sample"))
    #expect(
      folders.results.path(percentEncoded: false) == "/Packages/Sample/Tests/ConformanceResults/")
  }
}
