import TextEncoding
import XMLSyntax

/// Finds a document's encoding from its byte order mark and its XML declaration, as XML 1.0's
/// appendix F describes (https://www.w3.org/TR/xml/#sec-guessing), and decodes its bytes with
/// TextEncoding.
///
/// A declaration that contradicts the byte order mark, or the bytes' width, is fatal; so is an
/// encoding TextEncoding does not know, and so are bytes that are not legal in the encoding.
///
/// An encoding the transport gave, a response's `charset`, comes after the byte order mark and
/// before everything else, as RFC 7303 section 3.2 says; the declaration is then not consulted.
///
/// It lives apart from XMLSyntax, which reads text and depends on nothing, so that packages
/// TextEncoding's own tests use can parse XML without linking TextEncoding a second time.
public struct XMLDocumentDecoder: Sendable {
  let bytes: [UInt8]
  let transportEncoding: Encoding?

  public init(bytes: some Collection<UInt8>, transportEncoding: Encoding? = nil) {
    self.bytes = Array(bytes)
    self.transportEncoding = transportEncoding
  }

  /// The document's text, or the error that kept it from being decoded, for
  /// `XMLReader(decoded:)` and `XMLTreeBuilder(decoded:)`.
  public var decoded: Result<String, XMLSyntaxError> {
    Result { () throws(XMLSyntaxError) in try text(in: try encoding()) }
  }

  /// The encoding the bytes are in. Throws when they cannot be decoded with one.
  public func encoding() throws(XMLSyntaxError) -> Encoding {
    let byteOrderMark = Encoding.sniffBOM(bytes)
    if byteOrderMark == nil, let transportEncoding { return transportEncoding }
    let body = bytes.dropFirst(byteOrderMark.map(Self.byteOrderMarkLength) ?? 0)
    let detected = byteOrderMark ?? Self.utf16WithoutByteOrderMark(body)
    let declared = try Self.declaredEncoding(XMLDeclarationPrefix(body, encoding: detected))
    return try Self.encoding(detected: detected, declared: declared)
  }

  /// The document's text, without its byte order mark, decoded with `encoding`.
  public func text(in encoding: Encoding) throws(XMLSyntaxError) -> String {
    let byteOrderMark = Encoding.sniffBOM(bytes)
    let body = bytes.dropFirst(byteOrderMark.map(Self.byteOrderMarkLength) ?? 0)
    return try Self.decode(body, as: encoding)
  }

  private static func byteOrderMarkLength(_ encoding: Encoding) -> Int {
    encoding == .utf8 ? 3 : 2
  }

  /// UTF-16 recognized by the `<?` its declaration starts with, when there is no byte order
  /// mark.
  private static func utf16WithoutByteOrderMark(_ body: ArraySlice<UInt8>) -> Encoding? {
    if body.starts(with: [0x3C, 0x00, 0x3F, 0x00]) { return .utf16LE }
    if body.starts(with: [0x00, 0x3C, 0x00, 0x3F]) { return .utf16BE }
    return nil
  }

  private static func declaredEncoding(
    _ prefix: XMLDeclarationPrefix
  ) throws(XMLSyntaxError) -> Encoding? {
    guard let label = prefix.encodingLabel else { return nil }
    guard let encoding = Encoding(label: label), encoding != .replacement else {
      throw XMLSyntaxError(code: .unsupportedEncoding, position: .start)
    }
    return encoding
  }

  /// The encoding to decode with: the detected one, which the declaration must agree with, or
  /// else the declared one, or else UTF-8.
  private static func encoding(
    detected: Encoding?,
    declared: Encoding?
  ) throws(XMLSyntaxError) -> Encoding {
    guard let detected else {
      if let declared, isUTF16(declared) {
        throw XMLSyntaxError(code: .encodingMismatch, position: .start)
      }
      return declared ?? .utf8
    }
    guard let declared else { return detected }
    let agrees = isUTF16(detected) ? isUTF16(declared) : declared == detected
    guard agrees else { throw XMLSyntaxError(code: .encodingMismatch, position: .start) }
    return detected
  }

  /// Whether the encoding is UTF-16 of either byte order: the label `UTF-16` names
  /// little-endian, but a byte order mark decides.
  private static func isUTF16(_ encoding: Encoding) -> Bool {
    encoding == .utf16LE || encoding == .utf16BE
  }

  private static func decode(
    _ body: ArraySlice<UInt8>,
    as encoding: Encoding
  ) throws(XMLSyntaxError) -> String {
    var decoder = StreamingDecoder(encoding: encoding, errorMode: .fatal)
    do {
      return try decoder.decode(body, flush: true)
    } catch {
      let position = positionOfFirstError(in: body, as: encoding)
      throw XMLSyntaxError(code: .invalidByteSequence, position: position)
    }
  }

  /// Where in the text the first illegal bytes would be: after what decodes before them.
  /// Decodes a byte at a time, which only an error pays for.
  private static func positionOfFirstError(
    in body: ArraySlice<UInt8>,
    as encoding: Encoding
  ) -> XMLSourcePosition {
    var decoder = StreamingDecoder(encoding: encoding, errorMode: .fatal)
    var text = ""
    for byte in body {
      guard let decoded = try? decoder.decode([byte]) else { break }
      text += decoded
    }
    return XMLSourcePosition(atEndOf: text)
  }
}
