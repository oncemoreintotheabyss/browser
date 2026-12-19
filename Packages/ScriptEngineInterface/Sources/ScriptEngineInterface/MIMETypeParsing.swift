/// The MIME Sniffing Standard's parser, as a realm's classes need it: a body's `blob()` and
/// `formData()` read the type of their `Content-Type` headers.
///
/// The page supplies it, so that neither this seam nor a script engine depends on a MIME
/// type implementation.
///
/// https://mimesniff.spec.whatwg.org/#parsing-a-mime-type
public protocol MIMETypeParsing {
  /// Fetch's "extract a MIME type" from the value of a header list's `Content-Type`
  /// headers, combined, or nil for failure. The value is a byte string: each code point
  /// stands for a byte, U+0000 to U+00FF.
  ///
  /// https://fetch.spec.whatwg.org/#concept-header-extract-mime-type
  func extract(fromContentType value: String) -> ParsedMIMEType?

  /// `value`, an author's `Content-Type`, parsed as a MIME type, with its `charset` parameter
  /// set to `UTF-8` and serialized again; nil when it does not parse, has no `charset`, or
  /// its `charset` is already `UTF-8` in any case, so the value stays as it is.
  ///
  /// https://xhr.spec.whatwg.org/#dom-xmlhttprequest-send (step 4.4)
  func charsetRewrittenToUTF8(inContentType value: String) -> String?
}

/// A parsed MIME type, as far as a realm's classes read it.
public struct ParsedMIMEType: Equatable, Sendable {
  /// Its type and subtype, lowercased: `type/subtype`.
  public var essence: String

  /// Its parameters by name, names lowercased.
  public var parameters: [String: String]

  /// The MIME type, serialized.
  public var serialized: String

  public init(essence: String, parameters: [String: String], serialized: String) {
    self.essence = essence
    self.parameters = parameters
    self.serialized = serialized
  }
}
