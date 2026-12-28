import Foundation
import JSLexer
import JSParser
import Testing

/// A source file in `Tests/Fixtures/` and the listing expected for it.
///
/// `name.js` is parsed as a Script and `name.mjs` as a Module; `name.utf16.js` holds UTF-16 code
/// units, little-endian, so that it can hold lone surrogates. The expected listing is the file next
/// to it with the listing's extension appended to the name, or the syntax error.
struct Fixture: Sendable, CustomTestStringConvertible {
  /// What a fixture's listing shows.
  enum Listing: String, Sendable {
    /// The dump of the syntax tree, in `name.js.ast`.
    case syntaxTree = "ast"

    /// The dump of the scope analysis, in `name.js.scopes`.
    case scopes
  }

  static let root = URL(filePath: #filePath)
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .appending(path: "Fixtures")

  /// Path below `Tests/Fixtures/`, such as `Expressions/binary.js`.
  let path: String

  let listing: Listing

  var testDescription: String { path }

  private var sourceURL: URL { Self.root.appending(path: path) }

  private var expectedURL: URL { sourceURL.appendingPathExtension(listing.rawValue) }

  private var sourceType: JSSourceType { path.hasSuffix(".mjs") ? .module : .script }

  /// Every fixture below `folder` with a `listing`, in a stable order.
  static func all(in folder: String, listing: Listing) -> [Fixture] {
    let folderURL = root.appending(path: folder)
    let names = (try? FileManager.default.subpathsOfDirectory(atPath: folderURL.path)) ?? []
    return names.sorted()
      .filter { $0.hasSuffix(".js") || $0.hasSuffix(".mjs") }
      .map { Fixture(path: folder.isEmpty ? $0 : "\(folder)/\($0)", listing: listing) }
  }

  /// Whether the source is UTF-16 code units, little-endian, which may hold lone surrogates: a
  /// `name.utf16.js` file, parsed with `JSParser(codeUnits:)`.
  var isCodeUnits: Bool { path.hasSuffix(".utf16.js") }

  /// The source text, byte for byte. A `.utf16.js` source has its lone surrogates repaired.
  func source() throws -> String {
    guard !isCodeUnits else { return String(decoding: try codeUnits(), as: UTF16.self) }
    return try #require(String(validating: try Data(contentsOf: sourceURL), as: UTF8.self))
  }

  /// The source as UTF-16 code units: a `.utf16.js` file's, or the UTF-8 source's.
  func codeUnits() throws -> [UInt16] {
    guard isCodeUnits else { return Array(try source().utf16) }
    let bytes = Array(try Data(contentsOf: sourceURL))
    return stride(from: 0, to: bytes.count - 1, by: 2).map {
      UInt16(bytes[$0]) | UInt16(bytes[$0 + 1]) << 8
    }
  }

  func expectedListing() throws -> String {
    try String(contentsOf: expectedURL, encoding: .utf8)
  }

  /// The listing the parser actually produces for the source.
  func actualListing() throws -> String {
    let source = try source()
    let evalOptions = Self.evalOptions(of: source, at: path)
    let parser =
      isCodeUnits
      ? JSParser(codeUnits: try codeUnits(), sourceType: sourceType, evalOptions: evalOptions)
      : JSParser(source: source, sourceType: sourceType, evalOptions: evalOptions)
    do throws(JSSyntaxError) {
      let tree = try parser.parse()
      switch listing {
      case .scopes: return JSScopeAnalysis(tree: tree).dump(tree: tree)
      case .syntaxTree: return tree.dump()
      }
    } catch {
      return "SyntaxError at \(error.utf8Offset): \(error.message)\n"
    }
  }

  /// A fixture under `EvalCode/` is direct eval code whose first line names
  /// its options: `// eval options: strict, newTarget, superProperty,
  /// superCall, forbidsArguments`, any of them, and `#name` for each private
  /// name the classes around the eval declare.
  static func evalOptions(of source: String, at path: String) -> JSEvalOptions? {
    guard path.hasPrefix("EvalCode/") else { return nil }
    let firstLine = source.prefix { $0 != "\n" }
    let names = Set(
      firstLine.dropFirst("// eval options:".count).split(separator: ",").map {
        $0.trimmingCharacters(in: .whitespaces)
      })
    let privateNames = Set(names.filter { $0.hasPrefix("#") }.map { String($0.dropFirst()) })
    return JSEvalOptions(
      isStrict: names.contains("strict"), allowsNewTarget: names.contains("newTarget"),
      allowsSuperProperty: names.contains("superProperty"),
      allowsSuperCall: names.contains("superCall"),
      forbidsArguments: names.contains("forbidsArguments"), privateNames: privateNames)
  }

  /// Writes the actual listing as the expected one, unless there already is an expected listing.
  /// Only for creating a fixture; read what it wrote.
  func recordIfMissing() throws {
    guard !FileManager.default.fileExists(atPath: expectedURL.path) else { return }
    try actualListing().write(to: expectedURL, atomically: true, encoding: .utf8)
  }
}
