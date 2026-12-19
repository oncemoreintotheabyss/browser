import Infra

/// A request method: a byte sequence matching the `method` token production.
///
/// https://fetch.spec.whatwg.org/#concept-method
public struct Method: Sendable, Hashable, ExpressibleByStringLiteral, CustomStringConvertible {
  public let rawValue: String

  /// The method as given, without normalizing it.
  public init(_ rawValue: String) {
    self.rawValue = rawValue
  }

  public init(stringLiteral value: String) {
    self.init(value)
  }

  /// A method, "normalized": `DELETE`, `GET`, `HEAD`, `OPTIONS`, `POST`, and `PUT` in any case
  /// are uppercased; every other method stays as it is. `nil` when `rawValue` is not a method.
  ///
  /// https://fetch.spec.whatwg.org/#concept-method-normalize
  public init?(normalizing rawValue: String) {
    guard !rawValue.isEmpty, rawValue.unicodeScalars.allSatisfy(HTTPByte.isTokenCodePoint) else {
      return nil
    }
    let uppercased = rawValue.asciiUppercased()
    let normalized = ["DELETE", "GET", "HEAD", "OPTIONS", "POST", "PUT"].contains(uppercased)
    self.init(normalized ? uppercased : rawValue)
  }

  public static let get: Method = "GET"
  public static let head: Method = "HEAD"
  public static let post: Method = "POST"

  public var description: String { rawValue }

  /// `GET`, `HEAD`, or `POST`, exactly.
  ///
  /// https://fetch.spec.whatwg.org/#cors-safelisted-method
  public var isCORSSafelisted: Bool { [Self.get, Self.head, Self.post].contains(self) }

  /// Whether the method is only a read, with no effect the client asked for: `GET`, `HEAD`,
  /// `OPTIONS`, and `TRACE`. An unsafe method invalidates stored responses.
  ///
  /// https://www.rfc-editor.org/rfc/rfc9110#section-9.2.1
  public var isSafe: Bool {
    ["GET", "HEAD", "OPTIONS", "TRACE"].contains(rawValue)
  }

  /// Whether sending the request twice has the same effect as sending it once: the safe
  /// methods `GET`, `HEAD`, `OPTIONS`, and `TRACE`, and `PUT` and `DELETE`. Methods are
  /// case-sensitive.
  ///
  /// https://www.rfc-editor.org/rfc/rfc9110#section-9.2.2
  var isIdempotent: Bool {
    ["DELETE", "GET", "HEAD", "OPTIONS", "PUT", "TRACE"].contains(rawValue)
  }

  /// `CONNECT`, `TRACE`, or `TRACK`, in any case.
  ///
  /// https://fetch.spec.whatwg.org/#forbidden-method
  public var isForbidden: Bool {
    ["CONNECT", "TRACE", "TRACK"].contains(rawValue.asciiUppercased())
  }
}
