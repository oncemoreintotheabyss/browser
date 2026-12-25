import Foundation

/// Intl.Collator's comparison: Foundation's locale-aware string comparison,
/// which is the system's ICU collation, under a collator's resolved options.
public struct Collator: Sendable {
  public let options: CollatorOptions
  let foundationLocale: Locale

  public init(_ options: CollatorOptions) {
    self.options = options
    foundationLocale = Locale(identifier: Self.collationIdentifier(options))
  }

  /// The locale identifier Foundation collates by: the data locale with the
  /// collation type (`search` for searching) and the case order as Unicode
  /// extension keywords.
  static func collationIdentifier(_ options: CollatorOptions) -> String {
    let collation = options.usage == .search ? "search" : options.collation
    let collationKeyword = collation == "default" ? "" : "-co-\(collation)"
    return "\(options.locale)-u\(collationKeyword)-kf-\(options.caseFirst.rawValue)"
  }

  /// CompareStrings ( collator, x, y ): negative when `first` sorts first,
  /// positive when `second` does, zero when the collator finds them equal.
  ///
  /// ECMA-402 section 10.3.3.2: <https://tc39.es/ecma402/#sec-collator-comparestrings>
  public func compare(_ first: String, _ second: String) -> Int {
    var compareOptions = options.sensitivity.compareOptions
    if options.numeric { compareOptions.insert(.numeric) }
    let left = options.ignorePunctuation ? Self.withoutPunctuation(first) : first
    let right = options.ignorePunctuation ? Self.withoutPunctuation(second) : second
    let result = left.compare(right, options: compareOptions, locale: foundationLocale)
    return result.rawValue
  }

  /// A string without its spaces and punctuation, the characters a
  /// collation with `alternate=shifted` ignores below the quaternary level.
  static func withoutPunctuation(_ text: String) -> String {
    var scalars = String.UnicodeScalarView()
    for scalar in text.unicodeScalars where !isVariable(scalar) {
      scalars.append(scalar)
    }
    return String(scalars)
  }

  static func isVariable(_ scalar: Unicode.Scalar) -> Bool {
    if scalar.properties.isWhitespace { return true }
    switch scalar.properties.generalCategory {
    case .connectorPunctuation, .dashPunctuation, .openPunctuation, .closePunctuation,
      .initialPunctuation, .finalPunctuation, .otherPunctuation, .spaceSeparator,
      .lineSeparator, .paragraphSeparator:
      return true
    default:
      return false
    }
  }
}
