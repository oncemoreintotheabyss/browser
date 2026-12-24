import Foundation

/// Where the tests find the package, its fixtures, and the suites `script/bootstrap` fetched.
enum Suite {
  /// The package folder: three levels above this file.
  static let package = URL(filePath: #filePath)
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .deletingLastPathComponent()

  /// A file or folder in `Suites/`, such as `http-state/tests/data/parser`.
  static func url(_ path: String) -> URL {
    package.appending(path: "Suites/\(path)")
  }

  /// A file in `Tests/Fixtures/`.
  static func fixture(_ path: String) -> URL {
    package.appending(path: "Tests/Fixtures/\(path)")
  }

  /// One line per case name: control characters, non-ASCII, and the backslash written as
  /// `\u{...}`.
  static func escaped(_ text: String) -> String {
    text.unicodeScalars.map { scalar in
      (0x20...0x7E).contains(scalar.value) && scalar != "\\"
        ? String(scalar) : "\\u{\(String(scalar.value, radix: 16, uppercase: true))}"
    }.joined()
  }
}
