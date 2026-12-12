import Foundation
import ICU

/// A conformance file of the Unicode Character Database, fetched by
/// `script/bootstrap` into `Suites/ucd`, a checkout of the UCD mirror.
struct UnicodeConformanceFile {
  /// The Unicode version `script/bootstrap` fetches the files for: the
  /// mirror's commit it pins is tagged with it.
  static let fetchedVersion = "17.0.0"

  static let suiteFolder = URL(filePath: #filePath)
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .appending(path: "Suites/ucd")

  /// The Unicode version the system's ICU implements, such as `17.0.0`.
  static var systemVersion: String {
    var version = [UInt8](repeating: 0, count: 4)
    u_getUnicodeVersion(&version)
    return version.prefix(3).map(String.init).joined(separator: ".")
  }

  /// Whether the system's character properties are the ones the fetched
  /// files were written for. When they are not, a few characters will have
  /// changed class between the two versions and a few cases will differ.
  static var matchesSystemVersion: Bool {
    systemVersion == fetchedVersion
  }

  /// The file's lines that hold data: comments and blank lines removed.
  let lines: [Substring]

  /// The file at `path` in the mirror, such as `ucd/BidiTest.txt`.
  init(path: String) throws {
    let url = Self.suiteFolder.appending(path: path)
    let text = try String(contentsOf: url, encoding: .utf8)
    lines = text.split(separator: "\n").compactMap { line in
      let data = line.prefix { $0 != "#" }
      return data.allSatisfy(\.isWhitespace) ? nil : data
    }
  }

  /// The scalar for a hexadecimal code point such as `05D0`.
  static func scalar(_ hexadecimal: Substring) -> Unicode.Scalar? {
    UInt32(hexadecimal, radix: 16).flatMap(Unicode.Scalar.init)
  }
}
