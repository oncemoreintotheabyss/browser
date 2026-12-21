import Foundation
import Testing

@testable import JSONBenchmark

/// Each candidate parses `Tests/Fixtures/document.json` and serializes it back to JSON that
/// means the same, so the benchmark times work that is done right.
@Suite struct CandidateTests {
  static let fixture = URL(filePath: #filePath)
    .deletingLastPathComponent()  // JSONBenchmarkTests
    .deletingLastPathComponent()  // Tests
    .appending(path: "Fixtures/document.json")

  static func candidates() throws -> [any JSONCandidate] {
    [
      InfraCandidate(),
      JSONSerializationCandidate(),
      CodableCandidate(),
      try JavaScriptCoreCandidate(),
      JSInterpreterCandidate(),
    ]
  }

  @Test func eachCandidateSerializesWhatItParsedToTheSameValue() throws {
    let bytes = try Data(contentsOf: Self.fixture)
    let expected = try JSONSerialization.jsonObject(with: bytes) as? NSDictionary
    for candidate in try Self.candidates() {
      try candidate.prepare(String(decoding: bytes, as: UTF8.self))
      try candidate.parse()
      let written = try candidate.serialize()
      let value = try JSONSerialization.jsonObject(with: Data(written.utf8)) as? NSDictionary
      #expect(value == expected, "\(candidate.name) wrote \(written)")
    }
  }

  @Test func theReportHasARowPerDocumentCandidateAndJob() throws {
    let text = String(decoding: try Data(contentsOf: Self.fixture), as: UTF8.self)
    let documents = [Benchmark.Document(name: "document.json", text: text)]
    let rows = try Benchmark(warmUps: 0, rounds: 3).rows(
      documents: documents, candidates: try Self.candidates())

    #expect(rows.count == 10)
    #expect(Benchmark.report(rows).split(separator: "\n").count == 12)
  }
}
