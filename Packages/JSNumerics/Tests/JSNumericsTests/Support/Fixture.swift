import Foundation
import Testing

/// A fixture file under `Tests/Fixtures/`: where its cases came from, and the
/// cases themselves.
struct Fixture<Case: Decodable>: Decodable {
  let suite: String
  let commit: String
  let description: String
  let cases: [Case]

  /// Reads `Tests/Fixtures/<relativePath>`.
  init(_ relativePath: String) throws {
    let testsFolder = URL(filePath: #filePath)
      .deletingLastPathComponent()
      .deletingLastPathComponent()
      .deletingLastPathComponent()
    let file = testsFolder.appending(path: "Fixtures").appending(path: relativePath)
    let data = try Data(contentsOf: file)
    self = try JSONDecoder().decode(Self.self, from: data)
  }
}

/// The Number a fixture writes as JavaScript source text: "NaN", "-0",
/// "Infinity", "1e+21", "0.1". Read with Swift's own parser so that fixtures
/// do not depend on the code under test.
func number(_ text: String, sourceLocation: SourceLocation = #_sourceLocation) throws -> Double {
  try #require(Double(text), "Not a number in a fixture: \(text)", sourceLocation: sourceLocation)
}
