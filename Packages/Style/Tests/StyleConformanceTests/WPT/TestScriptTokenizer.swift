import Foundation

/// Tokens of the small part of JavaScript that web-platform-tests' CSS3
/// Selectors files use in their scripts: names, numbers, strings, template
/// literals with `${name}`, and punctuation.
enum TestScriptToken: Equatable {
  case name(String)
  case number(Double)
  case string(String)
  /// A template literal: text and the names interpolated between.
  case template([TemplatePart])
  case punctuation(String)

  enum TemplatePart: Equatable {
    case text(String)
    case name(String)
  }
}

struct TestScriptTokenizer {
  struct Failure: Error {
    var message: String
  }

  private let scalars: [Unicode.Scalar]
  private var position = 0

  init(_ text: String) {
    scalars = Array(text.unicodeScalars)
  }

  /// Punctuation of two characters, tried before single characters.
  private static let pairs: Set<String> = ["<=", ">=", "++", "=>", "==", "!=", "&&", "||"]

  static func tokens(_ text: String) throws -> [TestScriptToken] {
    var tokenizer = Self(text)
    var tokens: [TestScriptToken] = []
    while let token = try tokenizer.next() {
      tokens.append(token)
    }
    return tokens
  }

  private mutating func next() throws -> TestScriptToken? {
    skipWhitespaceAndComments()
    guard position < scalars.count else { return nil }
    let scalar = scalars[position]
    if scalar.properties.isAlphabetic || scalar == "_" || scalar == "$" {
      return .name(
        read { $0.properties.isAlphabetic || $0 == "_" || $0 == "$" || Self.isDigit($0) })
    }
    if Self.isDigit(scalar) {
      return .number(Double(read { Self.isDigit($0) || $0 == "." }) ?? 0)
    }
    if scalar == "'" || scalar == "\"" {
      return .string(try quoted(scalar))
    }
    if scalar == "`" {
      return .template(try template())
    }
    if position + 1 < scalars.count {
      let pair = String(scalar) + String(scalars[position + 1])
      if Self.pairs.contains(pair) {
        position += 2
        return .punctuation(pair)
      }
    }
    position += 1
    return .punctuation(String(scalar))
  }

  private static func isDigit(_ scalar: Unicode.Scalar) -> Bool {
    ("0"..."9").contains(scalar)
  }

  private mutating func read(while predicate: (Unicode.Scalar) -> Bool) -> String {
    var text = ""
    while position < scalars.count, predicate(scalars[position]) {
      text.unicodeScalars.append(scalars[position])
      position += 1
    }
    return text
  }

  private mutating func skipWhitespaceAndComments() {
    while position < scalars.count {
      let scalar = scalars[position]
      if scalar.properties.isWhitespace {
        position += 1
      } else if scalar == "/", position + 1 < scalars.count, scalars[position + 1] == "/" {
        while position < scalars.count, scalars[position] != "\n" { position += 1 }
      } else if scalar == "/", position + 1 < scalars.count, scalars[position + 1] == "*" {
        position += 2
        while position + 1 < scalars.count,
          !(scalars[position] == "*" && scalars[position + 1] == "/")
        {
          position += 1
        }
        position = min(position + 2, scalars.count)
      } else {
        return
      }
    }
  }

  /// The character a single-character escape stands for: `\n`, `\t`,
  /// `\r`, `\f`, `\v`, or the character itself.
  private static func escaped(_ scalar: Unicode.Scalar) -> Unicode.Scalar {
    switch scalar {
    case "n": "\n"
    case "t": "\t"
    case "r": "\r"
    case "f": "\u{0C}"
    case "v": "\u{0B}"
    default: scalar
    }
  }

  private mutating func quoted(_ quote: Unicode.Scalar) throws -> String {
    position += 1
    var text = ""
    while position < scalars.count, scalars[position] != quote {
      if scalars[position] == "\\", position + 1 < scalars.count {
        position += 1
        text.unicodeScalars.append(Self.escaped(scalars[position]))
      } else {
        text.unicodeScalars.append(scalars[position])
      }
      position += 1
    }
    guard position < scalars.count else { throw Failure(message: "unterminated string") }
    position += 1
    return text
  }

  private mutating func template() throws -> [TestScriptToken.TemplatePart] {
    position += 1
    var parts: [TestScriptToken.TemplatePart] = []
    var text = ""
    while position < scalars.count, scalars[position] != "`" {
      if scalars[position] == "$", position + 1 < scalars.count, scalars[position + 1] == "{" {
        if !text.isEmpty { parts.append(.text(text)) }
        text = ""
        position += 2
        let name = read { $0 != "}" }
        position += 1
        parts.append(.name(name.trimmingCharacters(in: .whitespaces)))
      } else {
        text.unicodeScalars.append(scalars[position])
        position += 1
      }
    }
    guard position < scalars.count else { throw Failure(message: "unterminated template") }
    position += 1
    if !text.isEmpty { parts.append(.text(text)) }
    return parts
  }
}
