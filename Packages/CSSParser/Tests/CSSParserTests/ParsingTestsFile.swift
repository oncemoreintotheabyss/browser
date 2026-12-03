import Foundation

/// One file of the css-parsing-tests suite that `script/bootstrap` fetches
/// into `Suites/`. A file is a JSON array that alternates between an input
/// and the result it should parse to.
struct ParsingTestsFile {
  /// The file's name without its `.json` extension.
  let name: String

  struct Case {
    /// The position of the case in the file, counting from zero.
    var index: Int
    var input: String
    var expected: JSONValue
  }

  struct MissingSuite: Error, CustomStringConvertible {
    var description: String { "Suites/css-parsing-tests is missing. Run script/bootstrap." }
  }

  struct UnexpectedShape: Error {}

  func cases() throws -> [Case] {
    let file = TokenizerCorpus.packageFolder
      .appending(path: "Suites/css-parsing-tests/\(name).json")
    guard FileManager.default.fileExists(atPath: file.path) else { throw MissingSuite() }
    let items = try JSONDecoder().decode([JSONValue].self, from: Data(contentsOf: file))
    return try stride(from: 0, to: items.count - 1, by: 2).map { position in
      guard case .string(let input) = items[position] else { throw UnexpectedShape() }
      return Case(index: position / 2, input: input, expected: items[position + 1])
    }
  }

  /// The cases that are known to fail: one index per line in
  /// `Tests/ExpectedFailures/css-parsing-tests/<name>.txt`. No file means
  /// none.
  func expectedFailures() -> Set<Int> {
    guard let contents = try? String(contentsOf: expectedFailuresFile, encoding: .utf8) else {
      return []
    }
    return Set(contents.split(separator: "\n").compactMap { Int($0) })
  }

  /// Writes the expected failures, or removes the file when there are none
  /// left.
  func writeExpectedFailures(_ indexes: Set<Int>) throws {
    if indexes.isEmpty {
      try? FileManager.default.removeItem(at: expectedFailuresFile)
    } else {
      let contents = indexes.sorted().map { "\($0)\n" }.joined()
      try contents.write(to: expectedFailuresFile, atomically: true, encoding: .utf8)
    }
  }

  private var expectedFailuresFile: URL {
    TokenizerCorpus.packageFolder
      .appending(path: "Tests/ExpectedFailures/css-parsing-tests/\(name).txt")
  }
}
