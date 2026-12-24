import ConformanceRunner
import Foundation

/// The http-state parser corpus as ConformanceRunner cases: one per `tests/data/parser/<id>-test`,
/// in identifier order, carrying the test file and its `<id>-expected` file.
struct HTTPStateParserCorpus: SuiteAdapter {
  /// One case: the headers the server sends and the expected file, both as isomorphic text.
  struct Input {
    var identifier: String
    var test: String
    var expected: String
  }

  var folder: URL

  func cases() throws -> [TestCase<Input>] {
    let names = try FileManager.default.contentsOfDirectory(
      atPath: folder.path(percentEncoded: false))
    let identifiers = names.filter { $0.hasSuffix("-test") }.map { String($0.dropLast(5)) }.sorted()
    return try identifiers.map { identifier in
      let input = Input(
        identifier: identifier,
        test: try isomorphicText(folder.appending(path: "\(identifier)-test")),
        expected: try isomorphicText(folder.appending(path: "\(identifier)-expected")))
      return TestCase(id: identifier, input: input)
    }
  }

  /// An erratum's correction is the expected file as it should read.
  func corrected(_ testCase: TestCase<Input>, by erratum: Erratum) throws -> TestCase<Input>? {
    guard let expected = try erratum.corrected(as: String.self) else { return nil }

    var input = testCase.input
    input.expected = expected
    return TestCase(id: testCase.id, input: input)
  }

  /// The file's bytes as code points, so the corpus's UTF-8 reaches the store as the server
  /// sent it.
  private func isomorphicText(_ url: URL) throws -> String {
    let bytes = try Data(contentsOf: url)
    return String(String.UnicodeScalarView(bytes.map { Unicode.Scalar($0) }))
  }
}
