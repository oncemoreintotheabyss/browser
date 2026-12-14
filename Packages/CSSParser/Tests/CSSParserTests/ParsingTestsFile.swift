import ConformanceRunner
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

  /// The file's ratchet: its cases are named by their index, and the ones known to fail are
  /// listed in `Tests/ExpectedFailures/css-parsing-tests/<name>.json.txt`.
  var ratchet: Ratchet {
    let row = ReportRow(
      name: "css-parsing-tests", area: .css, suite: "css-parsing-tests", path: "\(name).json",
      spec: "css-syntax-3")
    return Ratchet(row: row, folders: PackageFolders(package: TokenizerCorpus.packageFolder))
  }
}
