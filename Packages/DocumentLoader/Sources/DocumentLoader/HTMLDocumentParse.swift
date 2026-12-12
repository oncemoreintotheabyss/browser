import DOM
import DocumentParser
import TextEncoding

/// Bytes decoded and parsed into a new document, with the encoding they were decoded with.
///
/// The parser is not incremental, so "change the encoding" happens after a whole first pass:
/// when the encoding was tentative and a `meta` in the head declares an encoding
/// (`HeadMetaScan`), the standard's steps run on it, and if they call for a new encoding the bytes are
/// parsed again from memory with it, certain. That is the standard's own fallback (step 6
/// restarts the navigation without the network), with the same result for a parser that runs
/// no scripts.
///
/// https://html.spec.whatwg.org/multipage/parsing.html#changing-the-encoding-while-parsing
struct HTMLDocumentParse {
  var tree = DocumentTree()
  var document: NodeID
  var sniffed: SniffedEncoding

  init(bytes: [UInt8], sniffed: SniffedEncoding, isScriptingEnabled: Bool) {
    self.sniffed = sniffed
    let text = sniffed.encoding.decode(bytes)
    document = tree.parseDocument(text, isScriptingEnabled: isScriptingEnabled)
    guard sniffed.confidence == .tentative,
      let declared = HeadMetaScan.encoding(in: text, isScriptingEnabled: isScriptingEnabled)
    else { return }
    let changed = Self.change(from: sniffed.encoding, to: declared)
    self.sniffed = SniffedEncoding(encoding: changed, confidence: .certain)
    guard changed != sniffed.encoding else { return }
    tree = DocumentTree()
    document = tree.parseDocument(changed.decode(bytes), isScriptingEnabled: isScriptingEnabled)
  }

  /// Steps 1 to 4 of "change the encoding": the encoding to use from now on, with certainty.
  /// When it differs from `current`, step 6 parses again with it.
  static func change(from current: Encoding, to new: Encoding) -> Encoding {
    if current == .utf16BE || current == .utf16LE { return current }
    switch new {
    case .utf16BE, .utf16LE: return .utf8
    case .xUserDefined: return .windows1252
    default: return new
    }
  }
}
