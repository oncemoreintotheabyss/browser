import Foundation
import Infra

/// A parsed set-cookie-string: the cookie-name, cookie-value, and
/// cookie-attribute-list that RFC 6265bis (draft-ietf-httpbis-rfc6265bis-22)
/// section 5.6 produces, before the storage model (5.7) decides whether to
/// keep it.
struct SetCookie: Equatable {
  var name: [UInt8]
  var value: [UInt8]
  var attributes: [CookieAttribute]

  /// Parses a set-cookie-string, or returns nil when section 5.6 says to
  /// ignore it entirely.
  ///
  /// - Parameters:
  ///   - header: the field value, one code point per byte (isomorphic).
  ///   - defaultPath: the default-path of the request-uri (5.1.4), for a
  ///     `Path` attribute that is empty or does not start with `/`.
  ///   - now: the current time, for `Max-Age` and the lifetime limit.
  init?(parsing header: String, defaultPath: [UInt8], now: Date) {
    guard header.isIsomorphicString else { return nil }

    let bytes = header.isomorphicEncoded()
    guard !bytes.containsControlOtherThanTab else { return nil }

    let nameValuePair: ArraySlice<UInt8>
    var unparsedAttributes: ArraySlice<UInt8>
    if let semicolon = bytes.firstIndex(of: UInt8(ascii: ";")) {
      nameValuePair = bytes[..<semicolon]
      unparsedAttributes = bytes[semicolon...]
    } else {
      nameValuePair = bytes[...]
      unparsedAttributes = []
    }

    if let (name, value) = nameValuePair.split(atFirst: UInt8(ascii: "=")) {
      self.name = name.trimmingWhitespace
      self.value = value.trimmingWhitespace
    } else {
      self.name = []
      self.value = nameValuePair.trimmingWhitespace
    }
    guard self.name.count + self.value.count <= CookieLimits.nameAndValueOctets else { return nil }

    let parser = SetCookieAttributeParser(defaultPath: defaultPath, now: now)
    self.attributes = []
    while let cookieAV = Self.nextCookieAV(&unparsedAttributes) {
      if let attribute = parser.attribute(cookieAV) {
        attributes.append(attribute)
      }
    }
  }

  /// Steps 1 to 3 of parsing the unparsed-attributes: drops the leading `;`
  /// and consumes up to the next one. Nil when nothing is left.
  private static func nextCookieAV(
    _ unparsedAttributes: inout ArraySlice<UInt8>
  ) -> ArraySlice<UInt8>? {
    guard !unparsedAttributes.isEmpty else { return nil }

    unparsedAttributes = unparsedAttributes.dropFirst()
    let end = unparsedAttributes.firstIndex(of: UInt8(ascii: ";")) ?? unparsedAttributes.endIndex
    let cookieAV = unparsedAttributes[..<end]
    unparsedAttributes = unparsedAttributes[end...]

    return cookieAV
  }
}
