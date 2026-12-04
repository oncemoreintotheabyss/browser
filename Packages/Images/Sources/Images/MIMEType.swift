/// A MIME type's essence: its type and subtype, lowercased, without parameters.
///
/// Parsing follows the MIME Sniffing standard's "parse a MIME type" as far as
/// the essence goes (https://mimesniff.spec.whatwg.org/#parse-a-mime-type).
/// Parameters never make parsing fail, so they are skipped, not parsed: this
/// package only ever needs the essence. A full MIME type record belongs in a
/// package of its own.
public struct MIMEType: Sendable, Hashable, CustomStringConvertible {
  /// The type, for example "image". Lowercase.
  public let type: String
  /// The subtype, for example "png". Lowercase.
  public let subtype: String

  /// Parses `string`, returning `nil` where the standard's parser fails.
  public init?(parsing string: String) {
    // Code points, not characters: "\r\n" is one Swift character.
    let trimmed = Self.trimmingTrailingHTTPWhitespace(
      Self.trimmingLeadingHTTPWhitespace(string.unicodeScalars[...]))
    guard let slash = trimmed.firstIndex(of: "/") else { return nil }
    let type = trimmed[..<slash]
    let afterSlash = trimmed[trimmed.index(after: slash)...]
    // Only trailing whitespace: "text/ html" fails.
    let subtype = Self.trimmingTrailingHTTPWhitespace(afterSlash.prefix { $0 != ";" })
    guard Self.isToken(type), Self.isToken(subtype) else { return nil }
    self.type = String(String.UnicodeScalarView(type)).lowercased()
    self.subtype = String(String.UnicodeScalarView(subtype)).lowercased()
  }

  /// "type/subtype".
  public var essence: String { "\(type)/\(subtype)" }

  public var description: String { essence }

  /// An image MIME type: its type is "image".
  public var isImage: Bool { type == "image" }

  /// An XML MIME type: its subtype ends in "+xml", or its essence is
  /// "text/xml" or "application/xml".
  public var isXML: Bool {
    subtype.hasSuffix("+xml") || essence == "text/xml" || essence == "application/xml"
  }

  private typealias Scalars = Substring.UnicodeScalarView

  private static func isHTTPWhitespace(_ scalar: Unicode.Scalar) -> Bool {
    ["\t", "\n", "\r", " "].contains(scalar)
  }

  private static func trimmingLeadingHTTPWhitespace(_ scalars: Scalars) -> Scalars {
    scalars.drop(while: isHTTPWhitespace)
  }

  private static func trimmingTrailingHTTPWhitespace(_ scalars: Scalars) -> Scalars {
    guard let end = scalars.lastIndex(where: { !isHTTPWhitespace($0) }) else {
      return scalars[scalars.endIndex...]
    }
    return scalars[...end]
  }

  private static func isToken(_ scalars: Scalars) -> Bool {
    !scalars.isEmpty && scalars.allSatisfy(isTokenCodePoint)
  }

  /// HTTP token code points: "!#$%&'*+-.^_`|~", ASCII digits, ASCII letters.
  private static func isTokenCodePoint(_ scalar: Unicode.Scalar) -> Bool {
    guard scalar.isASCII else { return false }
    if "!#$%&'*+-.^_`|~".unicodeScalars.contains(scalar) { return true }
    return ("0"..."9").contains(scalar) || ("a"..."z").contains(scalar)
      || ("A"..."Z").contains(scalar)
  }
}
