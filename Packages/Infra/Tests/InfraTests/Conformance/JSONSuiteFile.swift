import Foundation
import Infra

/// One `.json` file of a JSON suite that `script/bootstrap` fetches into `Suites/`, read as
/// bytes: some are not UTF-8 on purpose.
struct JSONSuiteFile {
  /// The package root, found relative to this source file.
  static let packageRoot = URL(filePath: #filePath)
    .deletingLastPathComponent()  // Conformance
    .deletingLastPathComponent()  // InfraTests
    .deletingLastPathComponent()  // Tests
    .deletingLastPathComponent()  // Infra

  var name: String
  var bytes: [UInt8]

  /// Every `.json` file in `folder`, a path inside `Suites/`, sorted by name.
  static func all(in folder: String) throws -> [Self] {
    let directory = packageRoot.appending(path: "Suites/\(folder)", directoryHint: .isDirectory)
    let names = try FileManager.default.contentsOfDirectory(atPath: directory.path)
    return try names.filter { $0.hasSuffix(".json") }.sorted().map { name in
      Self(name: name, bytes: Array(try Data(contentsOf: directory.appending(path: name))))
    }
  }

  /// "Parse JSON bytes to an Infra value": UTF-8 decode, then parse; nil when it fails.
  var parsed: InfraValue? {
    InfraValue.parseJSONString(utf8Decoded)
  }

  /// Encoding's "UTF-8 decode": a leading byte order mark dropped, and each maximal ill-formed
  /// subsequence replaced by U+FFFD, which is how the standard library decodes too. Not
  /// TextEncoding's, which depends on Infra: linking it into Infra's tests links Infra twice.
  var utf8Decoded: String {
    let byteOrderMark: [UInt8] = [0xEF, 0xBB, 0xBF]
    let withoutMark = bytes.starts(with: byteOrderMark) ? Array(bytes.dropFirst(3)) : bytes
    return String(decoding: withoutMark, as: UTF8.self)
  }
}
