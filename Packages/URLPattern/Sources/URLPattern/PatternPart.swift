import Infra

/// One piece of a parsed pattern string: fixed text, or one matching group
/// with an optional fixed prefix and suffix, and a modifier.
/// https://urlpattern.spec.whatwg.org/#part
struct PatternPart: Sendable, Hashable {
  /// https://urlpattern.spec.whatwg.org/#part-type
  enum Kind: Sendable, Hashable {
    case fixedText
    /// Matches everything, greedily: `*`.
    case fullWildcard
    /// A group with a regular expression of the pattern's own.
    case regexp
    /// Matches up to the next delimiter: `:name`.
    case segmentWildcard
  }

  /// https://urlpattern.spec.whatwg.org/#part-modifier
  enum Modifier: Sendable, Hashable {
    case none
    case oneOrMore
    case optional
    case zeroOrMore

    /// https://urlpattern.spec.whatwg.org/#convert-a-modifier-to-a-string
    var string: String {
      switch self {
      case .none: ""
      case .oneOrMore: "+"
      case .optional: "?"
      case .zeroOrMore: "*"
      }
    }
  }

  var kind: Kind
  /// The fixed text, or a regexp group's regular expression.
  var value: String
  var modifier: Modifier
  var name = ""
  var prefix = ""
  var suffix = ""

  /// Whether the group was named in the pattern, not numbered by the parser.
  var hasCustomName: Bool {
    name.unicodeScalars.first?.isASCIIDigit == false
  }
}

/// Settings that change how a pattern string is parsed and matched.
/// https://urlpattern.spec.whatwg.org/#options
struct PatternOptions: Sendable, Hashable {
  /// Where a segment wildcard stops: one ASCII code point, or empty.
  var delimiterCodePoint: String
  /// A code point that becomes part of the group it is right before.
  var prefixCodePoint: String
  var ignoreCase = false

  /// https://urlpattern.spec.whatwg.org/#default-options
  static let `default` = PatternOptions(delimiterCodePoint: "", prefixCodePoint: "")

  /// https://urlpattern.spec.whatwg.org/#hostname-options
  static let hostname = PatternOptions(delimiterCodePoint: ".", prefixCodePoint: "")

  /// https://urlpattern.spec.whatwg.org/#pathname-options
  static let pathname = PatternOptions(delimiterCodePoint: "/", prefixCodePoint: "/")

  /// https://urlpattern.spec.whatwg.org/#generate-a-segment-wildcard-regexp
  var segmentWildcardRegexp: String {
    "[^" + PatternEscaper().regexp(delimiterCodePoint) + "]+?"
  }

  /// https://urlpattern.spec.whatwg.org/#full-wildcard-regexp-value
  static let fullWildcardRegexp = ".*"
}
