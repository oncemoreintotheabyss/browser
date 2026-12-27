import Foundation
import JSLexer
import Testing

/// A source file in `Tests/Fixtures/` and the token listing expected for it.
///
/// `name.js` is tokenized as a Script and `name.mjs` as a Module; `name.utf16.js` holds UTF-16
/// code units, little-endian, so that it can hold lone surrogates. The expected listing is the file
/// next to it with `.tokens` appended to the name: every token up to the end of the source or the
/// first lexical error, then the error if any.
struct Fixture: Sendable, CustomTestStringConvertible {
  static let root = URL(filePath: #filePath)
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .appending(path: "Fixtures")

  /// Path below `Tests/Fixtures/`, such as `Punctuators/all.js`.
  let path: String

  var testDescription: String { path }

  private var sourceURL: URL { Self.root.appending(path: path) }

  private var expectedURL: URL { sourceURL.appendingPathExtension("tokens") }

  private var sourceType: JSSourceType { path.hasSuffix(".mjs") ? .module : .script }

  /// Every fixture below `folder`, in a stable order.
  static func all(in folder: String) -> [Fixture] {
    let folderURL = root.appending(path: folder)
    let names = (try? FileManager.default.subpathsOfDirectory(atPath: folderURL.path)) ?? []
    return names.sorted()
      .filter { $0.hasSuffix(".js") || $0.hasSuffix(".mjs") }
      .map { Fixture(path: folder.isEmpty ? $0 : "\(folder)/\($0)") }
  }

  /// Whether the source is UTF-16 code units, little-endian, which may hold lone surrogates: a
  /// `name.utf16.js` file, tokenized with `JSLexer(codeUnits:)`.
  var isCodeUnits: Bool { path.hasSuffix(".utf16.js") }

  /// The source text, byte for byte. (`String(contentsOf:)` would drop a leading byte order mark.)
  func source() throws -> String {
    try #require(String(validating: try Data(contentsOf: sourceURL), as: UTF8.self))
  }

  /// The source as UTF-16 code units: a `.utf16.js` file's, or the UTF-8 source's.
  func codeUnits() throws -> [UInt16] {
    guard isCodeUnits else { return Array(try source().utf16) }
    let bytes = Array(try Data(contentsOf: sourceURL))
    return stride(from: 0, to: bytes.count - 1, by: 2).map {
      UInt16(bytes[$0]) | UInt16(bytes[$0 + 1]) << 8
    }
  }

  /// A lexer over the source.
  func lexer() throws -> JSLexer {
    isCodeUnits
      ? JSLexer(codeUnits: try codeUnits(), sourceType: sourceType)
      : JSLexer(source: try source(), sourceType: sourceType)
  }

  func expectedListing() throws -> String {
    try String(contentsOf: expectedURL, encoding: .utf8)
  }

  /// The listing the lexer actually produces for the source.
  func actualListing() throws -> String {
    var tokenizer = ContextTrackingTokenizer(lexer: try lexer())
    var tokens: [JSToken] = []
    do throws(JSLexicalError) {
      while tokens.last?.kind != .endOfFile {
        tokens.append(try tokenizer.nextToken())
      }
      return TokenListing.listing(of: tokens)
    } catch {
      return TokenListing.listing(of: tokens) + TokenListing.listing(of: error)
    }
  }

  /// Writes the actual listing as the expected one, unless there already is an expected listing.
  /// Only for creating a fixture; read what it wrote.
  func recordIfMissing() throws {
    guard !FileManager.default.fileExists(atPath: expectedURL.path) else { return }
    try actualListing().write(to: expectedURL, atomically: true, encoding: .utf8)
  }
}
