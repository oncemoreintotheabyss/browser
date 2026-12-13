/// One lexical token of a pattern string.
/// https://urlpattern.spec.whatwg.org/#token
struct PatternToken: Sendable, Hashable {
  /// https://urlpattern.spec.whatwg.org/#token-type
  enum Kind: Sendable, Hashable {
    /// `*`: a full wildcard, or the zero-or-more modifier.
    case asterisk
    /// A code point with no meaning in the pattern syntax.
    case char
    /// `}`.
    case close
    /// The end of the pattern string.
    case end
    /// A code point after a backslash.
    case escapedChar
    /// A code point the lenient policy let through where it is not valid.
    case invalidChar
    /// `:name`; the value is the name.
    case name
    /// `{`.
    case open
    /// `?` or `+`.
    case otherModifier
    /// `(regular expression)`; the value is what is inside the parentheses.
    case regexp
  }

  var kind: Kind
  /// The position, in code points, of the token's first code point.
  var index: Int
  var value: String
}

/// https://urlpattern.spec.whatwg.org/#tokenize-policy
enum PatternTokenizePolicy: Sendable {
  /// Code points that are invalid where they are become `invalidChar`
  /// tokens. The constructor string parser uses it.
  case lenient
  /// Invalid code points are an error.
  case strict
}
