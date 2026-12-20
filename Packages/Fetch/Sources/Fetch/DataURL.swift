import Infra
import MIMESniffing
import WebURL

/// A `data:` URL's MIME type and body: the "data: URL struct".
///
/// https://fetch.spec.whatwg.org/#data-url-struct
public struct DataURL: Sendable, Hashable {
  public var mimeType: MIMEType
  public var body: [UInt8]

  /// The "data: URL processor"; `nil` for failure.
  ///
  /// https://fetch.spec.whatwg.org/#data-url-processor
  public init?(_ dataURL: WebURL) {
    guard dataURL.scheme == "data" else { return nil }
    // Steps 2 to 8: the serialization without "data:" and without the fragment, split at the
    // first comma.
    let input = Array(dataURL.serialized(excludingFragment: true).unicodeScalars.dropFirst(5))
    guard let comma = input.firstIndex(of: ",") else { return nil }
    var mimeType = Array(Self.trimmingASCIIWhitespace(input[..<comma]))
    let encodedBody = HTTPByte.string(input[(comma + 1)...])
    var body = PercentDecoding.decode(Array(encodedBody.utf8))
    if let base64Start = Self.base64SuffixStart(mimeType) {
      guard let decoded = ForgivingBase64.decode(body.isomorphicDecoded()) else {
        return nil
      }
      body = decoded
      mimeType = Array(mimeType[..<base64Start])
    }
    var mimeTypeString = HTTPByte.string(mimeType)
    if ";".isCodeUnitPrefix(of: mimeTypeString) { mimeTypeString = "text/plain" + mimeTypeString }
    self.mimeType =
      MIMEType(parsing: mimeTypeString)
      ?? MIMEType(
        type: "text", subtype: "plain",
        parameters: [MIMEType.Parameter(name: "charset", value: "US-ASCII")])
    self.body = body
  }

  /// Step 10: where `;` followed by spaces and "base64" in any case begins, at the end of the
  /// MIME type, or `nil`. Removing from there is steps 10.4 to 10.6.
  private static func base64SuffixStart(_ mimeType: [Unicode.Scalar]) -> Int? {
    let base64 = Array("base64".unicodeScalars)
    guard mimeType.count >= base64.count + 1 else { return nil }
    let suffix = mimeType[(mimeType.count - base64.count)...]
    guard HTTPByte.string(suffix).asciiLowercased() == "base64" else { return nil }
    var index = mimeType.count - base64.count - 1
    while index >= 0, mimeType[index] == " " { index -= 1 }
    guard index >= 0, mimeType[index] == ";" else { return nil }
    return index
  }

  /// "Strip leading and trailing ASCII whitespace": TAB, LF, FF, CR, and SPACE.
  private static func trimmingASCIIWhitespace(
    _ scalars: ArraySlice<Unicode.Scalar>
  ) -> ArraySlice<Unicode.Scalar> {
    let isWhitespace = { (scalar: Unicode.Scalar) in "\t\n\u{0C}\r ".unicodeScalars.contains(scalar)
    }
    guard let start = scalars.firstIndex(where: { !isWhitespace($0) }),
      let end = scalars.lastIndex(where: { !isWhitespace($0) })
    else { return [] }
    return scalars[start...end]
  }
}
