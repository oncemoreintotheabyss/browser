import Infra

/// A parsed `Strict-Transport-Security` field value (RFC 6797 section 6.1): `max-age`, required,
/// and `includeSubDomains`. Directive names are case-insensitive, values may be quoted, unknown
/// directives are ignored, and a field with a repeated directive or any text that does not
/// fit the grammar is ignored as a whole.
///
/// https://www.rfc-editor.org/rfc/rfc6797.html#section-6.1
public struct StrictTransportSecurity: Sendable, Hashable {
  /// The greatest `max-age` kept: delta-seconds beyond it are taken as 2^31, as RFC 9111
  /// section 1.2.2 allows.
  public static let greatestMaxAge: Int64 = 2_147_483_648

  /// Seconds the host stays a Known HSTS Host; 0 removes it.
  public var maxAge: Int64
  public var includeSubDomains: Bool

  public init(maxAge: Int64, includeSubDomains: Bool = false) {
    self.maxAge = maxAge
    self.includeSubDomains = includeSubDomains
  }

  /// Parses one field value, or nil when the field must be ignored.
  public init?(parsing fieldValue: String) {
    var parser = STSDirectiveParser(fieldValue)
    guard let directives = parser.parse() else { return nil }

    var seen: Set<String> = []
    var maxAge: Int64?
    var includeSubDomains = false
    for (name, value) in directives {
      let lowercased = name.asciiLowercased()
      guard seen.insert(lowercased).inserted else { return nil }

      switch lowercased {
      case "max-age":
        guard let value, let seconds = Self.deltaSeconds(value) else { return nil }

        maxAge = seconds
      case "includesubdomains":
        guard value == nil else { return nil }

        includeSubDomains = true
      default:
        break
      }
    }
    guard let maxAge else { return nil }

    self.init(maxAge: maxAge, includeSubDomains: includeSubDomains)
  }

  /// `delta-seconds = 1*DIGIT`, capped at `greatestMaxAge`.
  static func deltaSeconds(_ text: String) -> Int64? {
    guard !text.isEmpty, text.unicodeScalars.allSatisfy(\.isASCIIDigit) else { return nil }

    let digits = text.drop { $0 == "0" }
    guard digits.count <= 10, let seconds = Int64(digits.isEmpty ? "0" : digits) else {
      return greatestMaxAge
    }

    return min(seconds, greatestMaxAge)
  }
}
