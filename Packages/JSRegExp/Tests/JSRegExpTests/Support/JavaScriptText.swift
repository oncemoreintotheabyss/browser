/// Reads the few JavaScript literals that ported and generated test262 tests are made of, as
/// source text, without evaluating anything.
enum JavaScriptText {
  /// The String value of the body of a string literal (the text between the quotes), as UTF-16
  /// code units. Escapes: `\uXXXX`, `\u{...}`, `\xXX`, the single-character escapes, `\0`, and
  /// line continuations.
  static func stringValue(_ body: Substring) -> [UInt16] {
    var units: [UInt16] = []
    var scalars = Array(body.unicodeScalars)[...]
    while let scalar = scalars.popFirst() {
      guard scalar == "\\", let escape = scalars.popFirst() else {
        units.append(contentsOf: String(scalar).utf16)
        continue
      }
      switch escape {
      case "u" where scalars.first == "{":
        let digits = scalars.dropFirst().prefix { $0 != "}" }
        scalars = scalars.dropFirst(digits.count + 2)
        appendCodePoint(hexValue(digits), to: &units)
      case "u", "x":
        let count = escape == "u" ? 4 : 2
        units.append(UInt16(hexValue(scalars.prefix(count))))
        scalars = scalars.dropFirst(count)
      case "\n", "\u{2028}", "\u{2029}": break
      default: units.append(contentsOf: String(simpleEscape(escape)).utf16)
      }
    }
    return units
  }

  /// The body and flags of the regular expression literal that starts at `text`'s first `/`, or
  /// nil if there is none.
  static func regularExpressionLiteral(in text: Substring) -> (body: String, flags: String)? {
    guard let start = text.firstIndex(of: "/") else { return nil }
    var body = ""
    var isInClass = false
    var index = text.index(after: start)
    while index < text.endIndex {
      let character = text[index]
      if character == "/" && !isInClass { break }
      if character == "\\" {
        body.append(character)
        index = text.index(after: index)
        guard index < text.endIndex else { return nil }
      } else if character == "[" {
        isInClass = true
      } else if character == "]" {
        isInClass = false
      }
      body.append(text[index])
      index = text.index(after: index)
    }
    guard index < text.endIndex else { return nil }
    let flags = text[text.index(after: index)...].prefix { $0.isLetter }
    return (body, String(flags))
  }

  /// Every quoted string in `text`, decoded.
  static func stringLiterals(in text: Substring) -> [[UInt16]] {
    var results: [[UInt16]] = []
    var rest = text
    while let open = rest.firstIndex(where: { $0 == "\"" || $0 == "'" }) {
      let quote = rest[open]
      var index = rest.index(after: open)
      while index < rest.endIndex && rest[index] != quote {
        index = rest.index(index, offsetBy: rest[index] == "\\" ? 2 : 1)
      }
      results.append(stringValue(rest[rest.index(after: open)..<index]))
      rest = rest[rest.index(after: index)...]
    }
    return results
  }

  static func hexValue(_ digits: some Sequence<Unicode.Scalar>) -> UInt32 {
    UInt32(String(String.UnicodeScalarView(digits)), radix: 16) ?? 0
  }

  static func appendCodePoint(_ value: UInt32, to units: inout [UInt16]) {
    if value < 0x10000 {
      units.append(UInt16(value))
    } else {
      units.append(UInt16(0xD800 + ((value - 0x10000) >> 10)))
      units.append(UInt16(0xDC00 + ((value - 0x10000) & 0x3FF)))
    }
  }

  private static func simpleEscape(_ escape: Unicode.Scalar) -> Unicode.Scalar {
    switch escape {
    case "b": "\u{8}"
    case "f": "\u{C}"
    case "n": "\n"
    case "r": "\r"
    case "t": "\t"
    case "v": "\u{B}"
    case "0": "\u{0}"
    default: escape
    }
  }
}
