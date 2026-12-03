import Foundation
import TextEncoding

/// One of the HTML resources of the web-platform-tests legacy multi-byte
/// decoding tests, such as `legacy-mb-tchinese/big5/big5_chars.html`.
///
/// The file is in a legacy encoding, named by its `<meta charset>`, and is a
/// row of spans, each holding one character as raw bytes:
///
///     <span data-cp="A7" data-bytes="A1 B1">..</span>
///
/// Upstream loads the file in an iframe, so the browser decodes it, and reads
/// each span's text. Here the whole file is decoded with the "decode" hook
/// and the spans are cut out of the resulting text.
struct WPTSpanFile {
  struct Span {
    /// The `data-cp` attribute: the code point the bytes were encoded from, in
    /// hexadecimal. Absent in the error files.
    let codePoint: String?
    /// The `data-bytes` attribute.
    let bytes: String?
    /// The span's text as decoded.
    let text: String
  }

  /// The value of the file's `<meta charset>`.
  let label: String
  let spans: [Span]

  /// - Parameter path: The file, relative to the suite's `encoding` folder.
  init(path: String) throws {
    let bytes = try Fixtures.bytes(at: Fixtures.wptEncoding.appending(path: path))
    label = try Self.charset(in: bytes)
    guard let encoding = Encoding(label: label) else {
      throw CocoaError(.fileReadUnknownStringEncoding)
    }
    let document = encoding.decode(bytes)

    spans = document.components(separatedBy: "<span").dropFirst().compactMap { piece in
      guard let tagEnd = piece.range(of: ">"),
        let textEnd = piece.range(of: "</span>", range: tagEnd.upperBound..<piece.endIndex)
      else { return nil }
      let attributes = String(piece[..<tagEnd.lowerBound])
      return Span(
        codePoint: Self.attribute("data-cp", in: attributes),
        bytes: Self.attribute("data-bytes", in: attributes),
        text: String(piece[tagEnd.upperBound..<textEnd.lowerBound])
      )
    }
  }

  /// Finds `charset="..."` near the start of the file. Everything before it is
  /// ASCII in these files, whatever the encoding.
  private static func charset(in bytes: [UInt8]) throws -> String {
    let head = String(bytes.prefix(1024).map { Character(Unicode.Scalar($0)) })
    guard let start = head.range(of: "charset=\""),
      let end = head.range(of: "\"", range: start.upperBound..<head.endIndex)
    else { throw CocoaError(.fileReadCorruptFile) }
    return String(head[start.upperBound..<end.lowerBound])
  }

  private static func attribute(_ name: String, in attributes: String) -> String? {
    guard let start = attributes.range(of: "\(name)=\""),
      let end = attributes.range(of: "\"", range: start.upperBound..<attributes.endIndex)
    else { return nil }
    return String(attributes[start.upperBound..<end.lowerBound])
  }
}
