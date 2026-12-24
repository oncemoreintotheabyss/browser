import Foundation

/// One file of JSONTestSuite's `test_parsing`, as fetched by `script/bootstrap` into
/// `Suites/JSONTestSuite`. Its bytes are read as they are: some files are not UTF-8.
struct JSONTestCase {
  /// What a parser must do with a file, from its name's prefix.
  enum Expectation {
    /// `y_`: the text is JSON and must parse.
    case accept
    /// `n_`: the text is not JSON and must be rejected.
    case reject
    /// `i_`: RFC 8259 lets a parser accept or reject it.
    case either
  }

  static let folder = Test262.packageRoot.appending(path: "Suites/JSONTestSuite/test_parsing")

  var name: String
  var expectation: Expectation
  var bytes: Data

  /// Every `.json` file in `test_parsing`, sorted by name.
  static func all() throws -> [Self] {
    let names = try FileManager.default.contentsOfDirectory(atPath: folder.path)
    return try names.filter { $0.hasSuffix(".json") }.sorted().map { name in
      Self(
        name: name,
        expectation: try expectation(of: name),
        bytes: try Data(contentsOf: folder.appending(path: name))
      )
    }
  }

  private static func expectation(of name: String) throws -> Expectation {
    switch name.prefix(2) {
    case "y_": .accept
    case "n_": .reject
    case "i_": .either
    default: throw UnknownPrefix(name: name)
    }
  }

  struct UnknownPrefix: Error {
    var name: String
  }
}
