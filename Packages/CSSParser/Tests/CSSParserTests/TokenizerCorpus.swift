import CSSParser
import Foundation

/// The css-tokenizer-tests corpus that `script/bootstrap` fetches into
/// `Suites/`. Upstream it has two folders of tests: `tests`, small cases
/// written for one tokenizer behavior each, and `tests-community`, whole
/// stylesheets of well-known projects. Each is one folder per category,
/// holding one folder per test case with a `source.css` and the
/// `tokens.json` it should produce.
struct TokenizerCorpus {
  static let packageFolder = URL(filePath: #filePath)
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .deletingLastPathComponent()

  let testsFolder: URL
  let expectedFailuresFolder = Self.packageFolder.appending(
    path: "Tests/ExpectedFailures/css-tokenizer-tests")

  /// - Parameter folder: The upstream folder of tests, `tests` or
  ///   `tests-community`.
  init(folder: String) {
    testsFolder = Self.packageFolder.appending(path: "Suites/css-tokenizer-tests/\(folder)")
  }

  struct MissingSuite: Error, CustomStringConvertible {
    var description: String { "Suites/css-tokenizer-tests is missing. Run script/bootstrap." }
  }

  /// The category folder names, sorted.
  func categories() throws -> [String] {
    guard FileManager.default.fileExists(atPath: testsFolder.path) else { throw MissingSuite() }
    return try folderNames(in: testsFolder)
  }

  /// The test case folder names of a category, sorted.
  func cases(in category: String) throws -> [String] {
    try folderNames(in: testsFolder.appending(path: category))
  }

  private func folderNames(in folder: URL) throws -> [String] {
    try FileManager.default.contentsOfDirectory(atPath: folder.path)
      .filter { !$0.hasPrefix(".") }
      .sorted()
  }

  /// Whether the tokenizer produces exactly the tokens the test case expects.
  func passes(category: String, case caseName: String) throws -> Bool {
    let folder = testsFolder.appending(path: category).appending(path: caseName)
    let source = try String(contentsOf: folder.appending(path: "source.css"), encoding: .utf8)
    let json = try Data(contentsOf: folder.appending(path: "tokens.json"))
    // The corpus lists comments as tokens. The specification's tokenizer
    // consumes them without producing a token, and so does ours.
    let expected = try JSONDecoder().decode([CorpusToken].self, from: json).filter {
      $0.type != "comment"
    }

    let utf8 = Array(source.utf8)
    let utf16Offsets = Self.utf16Offsets(of: source)
    var tokenizer = CSSTokenizer(source)
    let actual = tokenizer.remainingTokens().map {
      CorpusToken($0, source: utf8, utf16Offsets: utf16Offsets)
    }
    return actual.count == expected.count && zip(actual, expected).allSatisfy { $0.matches($1) }
  }

  /// For each UTF-8 offset in `text`, and the offset just past its end, the
  /// UTF-16 offset of the same place.
  static func utf16Offsets(of text: String) -> [Int] {
    var offsets: [Int] = []
    var utf16Offset = 0
    for scalar in text.unicodeScalars {
      offsets.append(contentsOf: repeatElement(utf16Offset, count: scalar.utf8.count))
      utf16Offset += scalar.utf16.count
    }
    offsets.append(utf16Offset)
    return offsets
  }

  /// The cases of a category that are known to fail: one name per line in
  /// `Tests/ExpectedFailures/css-tokenizer-tests/<category>.txt`. No file
  /// means none.
  func expectedFailures(in category: String) -> Set<String> {
    let file = expectedFailuresFile(for: category)
    guard let contents = try? String(contentsOf: file, encoding: .utf8) else { return [] }
    return Set(contents.split(separator: "\n").map(String.init))
  }

  /// Writes a category's expected failures, or removes the file when there
  /// are none left.
  func writeExpectedFailures(_ names: Set<String>, in category: String) throws {
    let file = expectedFailuresFile(for: category)
    if names.isEmpty {
      try? FileManager.default.removeItem(at: file)
    } else {
      let contents = names.sorted().joined(separator: "\n") + "\n"
      try contents.write(to: file, atomically: true, encoding: .utf8)
    }
  }

  private func expectedFailuresFile(for category: String) -> URL {
    expectedFailuresFolder.appending(path: "\(category).txt")
  }
}
