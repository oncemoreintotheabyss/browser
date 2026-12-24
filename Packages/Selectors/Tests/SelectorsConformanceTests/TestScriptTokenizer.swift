/// Tokens of the small part of JavaScript that web-platform-tests'
/// `css/selectors` scripts use around their helper calls: names, numbers,
/// strings, template literals, and punctuation.
enum TestScriptToken: Equatable {
  case name(String)
  case number(Double)
  case string(String)
  /// A template literal with substitutions. One without is a `string`.
  case template([TemplatePart])
  case punctuation(String)

  enum TemplatePart: Equatable {
    case text(String)
    /// The source of a substitution, to be tokenized on its own.
    case code(String)
  }
}

/// Splits a script into ``TestScriptToken``s, skipping white space and
/// comments. A regular expression literal is not recognized.
struct TestScriptTokenizer {
  private let scalars: [Unicode.Scalar]
  private var position = 0

  init(_ text: String) {
    scalars = Array(text.unicodeScalars)
  }

  /// Punctuation of two or three characters, tried longest first.
  private static let longPunctuation = [
    "===", "!==", "=>", "==", "!=", "&&", "||", "++", "<=", ">=",
  ]

  static func tokens(_ text: String) -> [TestScriptToken] {
    var tokenizer = Self(text)
    var tokens: [TestScriptToken] = []
    while let token = tokenizer.next() {
      tokens.append(token)
    }
    return tokens
  }

  private var current: Unicode.Scalar? {
    position < scalars.count ? scalars[position] : nil
  }

  private func scalar(at offset: Int) -> Unicode.Scalar? {
    position + offset < scalars.count ? scalars[position + offset] : nil
  }

  private mutating func next() -> TestScriptToken? {
    skipWhitespaceAndComments()
    guard let scalar = current else { return nil }
    if Self.startsName(scalar) {
      return .name(read { Self.startsName($0) || Self.isDigit($0) })
    }
    if Self.isDigit(scalar) {
      return .number(Double(read { Self.isDigit($0) || $0 == "." }) ?? 0)
    }
    if scalar == "'" || scalar == "\"" || scalar == "`" {
      return quoted(scalar)
    }
    for punctuation in Self.longPunctuation {
      let length = punctuation.unicodeScalars.count
      if (0..<length).map({ self.scalar(at: $0) }) == punctuation.unicodeScalars.map({ $0 }) {
        position += length
        return .punctuation(punctuation)
      }
    }
    position += 1
    return .punctuation(String(scalar))
  }

  private static func startsName(_ scalar: Unicode.Scalar) -> Bool {
    scalar.properties.isAlphabetic || scalar == "_" || scalar == "$"
  }

  private static func isDigit(_ scalar: Unicode.Scalar) -> Bool {
    ("0"..."9").contains(scalar)
  }

  private mutating func read(while predicate: (Unicode.Scalar) -> Bool) -> String {
    var text = String.UnicodeScalarView()
    while let scalar = current, predicate(scalar) {
      text.append(scalar)
      position += 1
    }
    return String(text)
  }

  private mutating func skipWhitespaceAndComments() {
    while let scalar = current {
      if scalar.properties.isWhitespace {
        position += 1
      } else if scalar == "/", self.scalar(at: 1) == "/" {
        while let inComment = current, inComment != "\n" { position += 1 }
      } else if scalar == "/", self.scalar(at: 1) == "*" {
        position += 2
        while current != nil, !(current == "*" && self.scalar(at: 1) == "/") { position += 1 }
        position = min(position + 2, scalars.count)
      } else {
        return
      }
    }
  }

  /// A string or template literal. An unterminated one ends the script.
  private mutating func quoted(_ quote: Unicode.Scalar) -> TestScriptToken? {
    position += 1
    var parts: [TestScriptToken.TemplatePart] = []
    var text = String.UnicodeScalarView()
    while let scalar = current, scalar != quote {
      if quote == "`", scalar == "$", self.scalar(at: 1) == "{" {
        parts.append(.text(String(text)))
        text = String.UnicodeScalarView()
        parts.append(.code(substitution()))
        continue
      }
      position += 1
      guard scalar == "\\" else {
        text.append(scalar)
        continue
      }
      guard let escaped = escape() else { return nil }
      text.append(escaped)
    }
    guard current != nil else { return nil }
    position += 1
    guard !parts.isEmpty else { return .string(String(text)) }
    return .template(parts + [.text(String(text))])
  }

  /// The source of a template literal's `${...}`, without the braces.
  private mutating func substitution() -> String {
    position += 2
    var depth = 1
    var code = String.UnicodeScalarView()
    while let scalar = current {
      position += 1
      depth += scalar == "{" ? 1 : scalar == "}" ? -1 : 0
      if depth == 0 { break }
      code.append(scalar)
    }
    return String(code)
  }

  /// What the escape after a backslash stands for.
  private mutating func escape() -> Unicode.Scalar? {
    guard let scalar = current else { return nil }
    position += 1
    switch scalar {
    case "n": return "\n"
    case "r": return "\r"
    case "t": return "\t"
    case "f": return "\u{0C}"
    case "v": return "\u{0B}"
    case "u":
      let digits = String(
        String.UnicodeScalarView(scalars[position..<min(position + 4, scalars.count)]))
      position += 4
      return UInt32(digits, radix: 16).flatMap(Unicode.Scalar.init)
    default: return scalar
    }
  }
}
