/// The grammar of RFC 6797 section 6.1, with RFC 9110's `token`, `quoted-string`, and `OWS`:
///
///     [ directive ] *( ";" [ directive ] )
///     directive = directive-name [ "=" directive-value ]
///     directive-value = token / quoted-string
///
/// https://www.rfc-editor.org/rfc/rfc6797.html#section-6.1
struct STSDirectiveParser {
  private let scalars: [Unicode.Scalar]
  private var index = 0

  init(_ text: String) {
    scalars = Array(text.unicodeScalars)
  }

  /// Each directive's name and, when it has one, its value unquoted; nil when the text does not
  /// fit the grammar.
  mutating func parse() -> [(name: String, value: String?)]? {
    var directives: [(name: String, value: String?)] = []
    while true {
      skipWhitespace()
      if index < scalars.count, scalars[index] != ";" {
        guard let directive = parseDirective() else { return nil }

        directives.append(directive)
        skipWhitespace()
      }
      guard index < scalars.count else { return directives }
      guard scalars[index] == ";" else { return nil }

      index += 1
    }
  }

  private mutating func parseDirective() -> (name: String, value: String?)? {
    guard let name = parseToken() else { return nil }

    skipWhitespace()
    guard index < scalars.count, scalars[index] == "=" else { return (name, nil) }

    index += 1
    skipWhitespace()
    guard
      let value = index < scalars.count && scalars[index] == "\""
        ? parseQuotedString() : parseToken()
    else { return nil }

    return (name, value)
  }

  private mutating func parseToken() -> String? {
    let start = index
    while index < scalars.count, Self.isTokenCharacter(scalars[index]) { index += 1 }
    guard index > start else { return nil }

    return String(String.UnicodeScalarView(scalars[start..<index]))
  }

  /// `DQUOTE *( qdtext / quoted-pair ) DQUOTE`, unescaped.
  private mutating func parseQuotedString() -> String? {
    index += 1
    var result = String.UnicodeScalarView()
    while index < scalars.count {
      let scalar = scalars[index]
      index += 1
      switch scalar {
      case "\"":
        return String(result)
      case "\\":
        guard index < scalars.count, Self.isQuotedPairCharacter(scalars[index]) else { return nil }

        result.append(scalars[index])
        index += 1
      default:
        guard Self.isQuotedTextCharacter(scalar) else { return nil }

        result.append(scalar)
      }
    }
    return nil
  }

  private mutating func skipWhitespace() {
    while index < scalars.count, scalars[index] == " " || scalars[index] == "\t" { index += 1 }
  }

  /// `tchar`: https://www.rfc-editor.org/rfc/rfc9110.html#section-5.6.2
  static func isTokenCharacter(_ scalar: Unicode.Scalar) -> Bool {
    ASCII.isAlpha(scalar) || ASCII.isDigit(scalar)
      || "!#$%&'*+-.^_`|~".unicodeScalars.contains(scalar)
  }

  /// `qdtext`: tab, space, `!`, `#` to `[`, `]` to `~`, and obs-text.
  static func isQuotedTextCharacter(_ scalar: Unicode.Scalar) -> Bool {
    switch scalar.value {
    case 0x09, 0x20, 0x21, 0x23...0x5B, 0x5D...0x7E, 0x80...0xFF: true
    default: false
    }
  }

  /// What may follow a backslash: tab, space, visible ASCII, and obs-text.
  static func isQuotedPairCharacter(_ scalar: Unicode.Scalar) -> Bool {
    switch scalar.value {
    case 0x09, 0x20...0x7E, 0x80...0xFF: true
    default: false
    }
  }
}
