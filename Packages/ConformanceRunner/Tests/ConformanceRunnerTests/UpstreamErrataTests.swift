import Foundation
import Testing

@testable import ConformanceRunner

struct UpstreamErrataTests {
  /// Lowercases `c`, as the fixture's erratum says is correct, and gets `b` wrong, as the list
  /// expects.
  static func lowercaseC(_ testCase: TestCase<SampleCase>) -> Outcome {
    let input = testCase.input.input
    let actual = input == "c" ? "c" : input == "b" ? "b" : input.uppercased()
    return .comparing(expected: testCase.input.output, actual: actual)
  }

  func ratchet(errata: String) -> Ratchet {
    Ratchet(
      row: SampleCase.row, folders: Fixtures.packageFolders(errata: errata), environment: .init())
  }

  @Test func readsTheErrataOfARow() throws {
    let folders = Fixtures.packageFolders(errata: "UpstreamErrata")
    let errata = try UpstreamErrataList(file: folders.upstreamErrataList(for: SampleCase.row))
      .read()
    #expect(errata.map(\.id) == ["c"])
    #expect(errata.first?.link == "https://example.com/sample/issues/1")
    #expect(try errata.first?.corrected(as: SampleCase.self)?.output == "c")
  }

  @Test func aRowWithoutAFileHasNoErrata() throws {
    let folders = Fixtures.packageFolders()
    #expect(
      try UpstreamErrataList(file: folders.upstreamErrataList(for: SampleCase.row)).read() == [])
  }

  @Test func checksAnErratumsCaseAgainstTheCorrectedExpectation() async throws {
    let ratchet = ratchet(errata: "UpstreamErrata")
    let results = try await ratchet.run(SampleCase.adapter(ratchet.folders), Self.lowercaseC)
    #expect(results.first { $0.id == "c" }?.outcome == .pass)
    let record = try #require(try RatchetTests().records(in: ratchet.folders.results).first)
    #expect(record.errata == 1)
    #expect(record.passing == 3)
  }

  @Test func failsWhenUpstreamNowAgrees() async throws {
    let ratchet = ratchet(errata: "UpstreamErrata")
    try await withKnownIssue {
      try await ratchet.run(SampleCase.adapter(ratchet.folders), RatchetTests.uppercase)
    } matching: { issue in
      issue.comments.contains { $0.rawValue.contains("upstream now agrees") }
    }
  }

  @Test func anErratumWithoutACorrectionIsNotRun() async throws {
    let ratchet = ratchet(errata: "UpstreamErrataWithoutCorrection")
    let results = try await ratchet.run(SampleCase.adapter(ratchet.folders), Self.lowercaseC)
    #expect(results.first { $0.id == "c" }?.outcome.isRun == false)
  }

  @Test func anErratumThatNamesNoCaseIsAProblem() async throws {
    let ratchet = ratchet(errata: "UpstreamErrata")
    let adapter = JSONDataFile<SampleCase>(file: ratchet.upstream) {
      $0.input == "c" ? "d" : $0.input
    }
    try await withKnownIssue {
      try await ratchet.run(adapter) { testCase in
        testCase.id == "b" ? .fail(expected: "B", actual: "b") : .pass
      }
    } matching: { issue in
      issue.comments.contains { $0.rawValue.contains("names no case") }
    }
  }
}
