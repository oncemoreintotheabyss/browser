import Foundation

/// What to run from one folder of the web-platform-tests legacy multi-byte
/// decoding tests, for example `encoding/legacy-mb-tchinese/big5/`. One JSON
/// file per folder, `Tests/Fixtures/WPTData/<folder>/decode.json`:
///
///     {
///       "folder": "legacy-mb-tchinese/big5",
///       "characterFiles": [
///         { "upstream": "big5-decode.html", "resource": "big5_chars.html" }
///       ],
///       "encoderMappings": { "A5": "5C" },
///       "errorFiles": [
///         {
///           "upstream": "big5-decode-errors.html", "resource": "big5_errors.html",
///           "cases": [{ "name": "pointer is null: C8 F2", "expected": "FFFD" }]
///         }
///       ]
///     }
///
/// A character file is a resource whose spans each hold the bytes one code
/// point encodes to; decoded, a span has to be that code point again.
/// `encoderMappings` lists the code points the standard's encoder maps to
/// bytes that decode to a different code point (hexadecimal, both sides).
///
/// An error file is a resource of malformed sequences; its cases are the
/// names and expected texts from the upstream test's script, ported by hand,
/// in the order of the resource's spans.
struct LegacyDecodeManifest: Decodable {
  struct CharacterFile: Decodable {
    let upstream: String
    let resource: String
  }

  struct ErrorFile: Decodable {
    let upstream: String
    let resource: String
    let cases: [ErrorCase]
  }

  struct ErrorCase: Decodable {
    let name: String
    let expected: String
  }

  /// The folder, relative to the suite's `encoding` folder.
  let folder: String
  let characterFiles: [CharacterFile]
  let encoderMappings: [String: String]?
  let errorFiles: [ErrorFile]

  /// - Parameter path: The manifest, relative to `Tests/Fixtures`.
  init(path: String) throws {
    let data = try Data(contentsOf: Fixtures.root.appending(path: path))
    self = try JSONDecoder().decode(LegacyDecodeManifest.self, from: data)
  }

  /// Every `decode.json` under `Tests/Fixtures/WPTData`, relative to `Tests/Fixtures`.
  static let paths: [String] = {
    let folder = Fixtures.root.appending(path: "WPTData")
    let files = FileManager.default.enumerator(at: folder, includingPropertiesForKeys: nil)
    let urls = files?.compactMap { $0 as? URL } ?? []
    let prefix = Fixtures.root.path + "/"
    return
      urls
      .filter { $0.lastPathComponent == "decode.json" }
      .map { String($0.path.dropFirst(prefix.count)) }
      .sorted()
  }()
}
