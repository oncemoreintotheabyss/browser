import Foundation
import Testing

/// An IDL source in `Tests/Fixtures/` and the listing expected for it, in the file next to it
/// with the listing's extension appended to the name.
///
/// To add a case, add `name.webidl`, run the tests once with `WEBIDL_RECORD_FIXTURES=1` to write
/// the listing, then read the listing and check it against the specification before committing it.
struct Fixture: Sendable, CustomTestStringConvertible {
  static let testsRoot = URL(filePath: #filePath)
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .deletingLastPathComponent()

  static let root = testsRoot.appending(path: "Fixtures")

  /// Path below `Tests/Fixtures/`, such as `Lexer/numbers.webidl`.
  let path: String

  /// The extension of the listing, such as `tokens`.
  let listing: String

  var testDescription: String { path }

  var sourceName: String { URL(filePath: path).lastPathComponent }

  private var sourceURL: URL { Self.root.appending(path: path) }

  private var expectedURL: URL { sourceURL.appendingPathExtension(listing) }

  /// Every `.webidl` fixture in `folder`, in a stable order.
  static func all(in folder: String, listing: String) -> [Fixture] {
    let folderURL = root.appending(path: folder)
    let names = (try? FileManager.default.contentsOfDirectory(atPath: folderURL.path)) ?? []
    return names.sorted()
      .filter { $0.hasSuffix(".webidl") }
      .map { Fixture(path: "\(folder)/\($0)", listing: listing) }
  }

  /// The source text, byte for byte.
  func source() throws -> String {
    try #require(String(validating: try Data(contentsOf: sourceURL), as: UTF8.self))
  }

  /// Compares `actual` with the expected listing, first writing it as the expected listing when
  /// there is none and `WEBIDL_RECORD_FIXTURES` is set.
  func expectListing(_ actual: String) throws {
    let recording = ProcessInfo.processInfo.environment["WEBIDL_RECORD_FIXTURES"] != nil
    if recording && !FileManager.default.fileExists(atPath: expectedURL.path) {
      try actual.write(to: expectedURL, atomically: true, encoding: .utf8)
    }
    let expected = try String(contentsOf: expectedURL, encoding: .utf8)
    #expect(actual == expected, "\(path)")
  }
}
