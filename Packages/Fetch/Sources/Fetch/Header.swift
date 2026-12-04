/// A header: a name and a value, both byte sequences. Here each is a `String` whose code points
/// are the bytes, U+0000 to U+00FF (an isomorphic decoding), so Latin-1 bytes survive and
/// names compare as bytes.
///
/// https://fetch.spec.whatwg.org/#concept-header
public struct Header: Sendable, Hashable {
  public var name: String
  public var value: String

  /// A header, without checking that `name` is a header name or `value` a header value.
  /// `HeaderList`'s operations that take outside input check; use `isValid` for the rest.
  public init(name: String, value: String) {
    self.name = name
    self.value = value
  }

  /// Whether `name` is a header name and `value` a header value.
  public var isValid: Bool { Self.isName(name) && Self.isValue(value) }

  /// A header name: a byte sequence that matches the `field-name` token production.
  ///
  /// https://fetch.spec.whatwg.org/#header-name
  public static func isName(_ name: String) -> Bool {
    !name.isEmpty && name.unicodeScalars.allSatisfy(HTTPByte.isTokenCodePoint)
  }

  /// A header value: no leading or trailing HTTP tab or space bytes, and no 0x00 (NUL) or HTTP
  /// newline bytes. Every code point must be a byte, U+00FF or below.
  ///
  /// https://fetch.spec.whatwg.org/#header-value
  public static func isValue(_ value: String) -> Bool {
    let scalars = value.unicodeScalars
    if let first = scalars.first, HTTPByte.isTabOrSpace(first) { return false }
    if let last = scalars.last, HTTPByte.isTabOrSpace(last) { return false }
    return scalars.allSatisfy { scalar in
      scalar.value <= 0xFF && scalar != "\0" && scalar != "\n" && scalar != "\r"
    }
  }

  /// "Normalize" a potential value: remove leading and trailing HTTP whitespace bytes.
  ///
  /// https://fetch.spec.whatwg.org/#concept-header-value-normalize
  public static func normalize(_ potentialValue: String) -> String {
    let scalars = Array(potentialValue.unicodeScalars)
    guard let start = scalars.firstIndex(where: { !HTTPByte.isWhitespace($0) }),
      let end = scalars.lastIndex(where: { !HTTPByte.isWhitespace($0) })
    else { return "" }
    return HTTPByte.string(scalars[start...end])
  }
}
