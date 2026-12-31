/// The Fetch Standard's rules for headers, which a realm's `Headers` class applies: which
/// names and values are valid, which headers a guard filters out, and how a header list is
/// read back.
///
/// The page supplies them from its Fetch implementation, so that neither this seam nor a
/// script engine depends on one. Names and values are byte strings: each code point stands
/// for a byte, U+0000 to U+00FF.
///
/// https://fetch.spec.whatwg.org/#headers-class
public protocol FetchHeaderRules {
  /// Whether `name` is a header name: a `field-name` token.
  ///
  /// https://fetch.spec.whatwg.org/#header-name
  func isName(_ name: String) -> Bool

  /// Whether `value` is a header value: no leading or trailing tab or space, and no NUL or
  /// newline.
  ///
  /// https://fetch.spec.whatwg.org/#header-value
  func isValue(_ value: String) -> Bool

  /// `value` with leading and trailing HTTP whitespace removed.
  ///
  /// https://fetch.spec.whatwg.org/#concept-header-value-normalize
  func normalize(_ value: String) -> String

  /// Whether a `request` guard drops the header.
  ///
  /// https://fetch.spec.whatwg.org/#forbidden-request-header
  func isForbiddenRequestHeader(_ header: HeaderEntry) -> Bool

  /// Whether a `response` guard drops a header of this name.
  ///
  /// https://fetch.spec.whatwg.org/#forbidden-response-header-name
  func isForbiddenResponseHeaderName(_ name: String) -> Bool

  /// Whether a `request-no-cors` guard keeps the header.
  ///
  /// https://fetch.spec.whatwg.org/#no-cors-safelisted-request-header
  func isNoCORSSafelistedRequestHeader(_ header: HeaderEntry) -> Bool

  /// Whether a `request-no-cors` guard keeps headers of this name, whatever their value.
  ///
  /// https://fetch.spec.whatwg.org/#no-cors-safelisted-request-header-name
  func isNoCORSSafelistedRequestHeaderName(_ name: String) -> Bool

  /// Whether a `request-no-cors` guard removes headers of this name after each change.
  ///
  /// https://fetch.spec.whatwg.org/#privileged-no-cors-request-header-name
  func isPrivilegedNoCORSRequestHeaderName(_ name: String) -> Bool

  /// The values of the headers named `name`, combined, or nil when there is none.
  ///
  /// https://fetch.spec.whatwg.org/#concept-header-list-get
  func combinedValue(of name: String, in headers: [HeaderEntry]) -> String?

  /// The list as iteration shows it: one header per lowercased name, sorted, values
  /// combined, `set-cookie` headers kept apart.
  ///
  /// https://fetch.spec.whatwg.org/#concept-header-list-sort-and-combine
  func sortedAndCombined(_ headers: [HeaderEntry]) -> [HeaderEntry]

  /// The length of the body that the headers' `Content-Length` gives, or nil when they give
  /// none, or values that disagree: what an `XMLHttpRequest`'s progress events tell as their
  /// total.
  ///
  /// A page whose rules do not read lengths need not implement it: the default knows none.
  ///
  /// https://fetch.spec.whatwg.org/#header-list-extract-a-length
  func extractedLength(from headers: [HeaderEntry]) -> Int?
}

extension FetchHeaderRules {
  public func extractedLength(from headers: [HeaderEntry]) -> Int? { nil }
}

/// One header of a list, as it crosses the seam.
public struct HeaderEntry: Equatable, Sendable {
  public var name: String
  public var value: String

  public init(name: String, value: String) {
    self.name = name
    self.value = value
  }
}
