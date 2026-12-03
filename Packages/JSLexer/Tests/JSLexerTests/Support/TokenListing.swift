import JSLexer

/// Writes tokens as text, one per line, so that expected output can live in fixture files:
///
///     1:0 identifierName var keyword
///     1:4 identifierName a
///     2:0 newline numericLiteral decimal number 1.5
///
/// The columns are `line:utf8Column`, `newline` when a line terminator precedes the token, the kind,
/// and the kind's details. Code units outside printable ASCII are written as `\uXXXX`.
enum TokenListing {
  static func listing(of tokens: [JSToken]) -> String {
    tokens.map { line(for: $0) + "\n" }.joined()
  }

  static func listing(of error: JSLexicalError) -> String {
    "\(error.position.line):\(error.position.utf8Column) \(error.kind.rawValue)\n"
  }

  private static func line(for token: JSToken) -> String {
    var fields = ["\(token.start.line):\(token.start.utf8Column)"]
    if token.isPrecededByLineTerminator {
      fields.append("newline")
    }
    fields.append(contentsOf: self.fields(for: token.kind))
    return fields.joined(separator: " ")
  }

  private static func fields(for kind: JSTokenKind) -> [String] {
    switch kind {
    case .endOfFile:
      ["endOfFile"]
    case .identifierName(let identifier):
      ["identifierName"] + fields(for: identifier)
    case .numericLiteral(let literal):
      ["numericLiteral", "\(literal.notation)"] + fields(for: literal.value)
    case .privateIdentifier(let identifier):
      ["privateIdentifier"] + fields(for: identifier)
    case .punctuator(let punctuator):
      ["punctuator", punctuator.rawValue]
    case .regularExpressionLiteral(let literal):
      [
        "regularExpressionLiteral",
        "/\(escaped(Array(literal.body.utf16)))/\(escaped(Array(literal.flags.utf16)))",
      ]
    case .stringLiteral(let literal):
      ["stringLiteral", quoted(literal.value)] + flags(for: literal)
    case .template(let element):
      [
        "template", "\(element.position)", "cooked", element.cooked.map(quoted) ?? "none", "raw",
        quoted(element.raw),
      ]
    }
  }

  private static func fields(for identifier: JSIdentifierName) -> [String] {
    var fields = [escaped(Array(identifier.name.utf16))]
    if identifier.keyword != nil {
      fields.append("keyword")
    }
    if identifier.containsEscape {
      fields.append("escaped")
    }
    return fields
  }

  private static func fields(for value: JSNumericLiteral.Value) -> [String] {
    switch value {
    case .bigInt(let digits): ["bigInt", digits]
    case .number(let number): ["number", "\(number)"]
    }
  }

  private static func flags(for literal: JSStringLiteral) -> [String] {
    var flags: [String] = []
    if literal.containsEscape {
      flags.append("escaped")
    }
    if literal.containsLegacyOctalEscape {
      flags.append("legacyOctal")
    }
    return flags
  }

  private static func quoted(_ codeUnits: [UInt16]) -> String {
    "\"" + escaped(codeUnits) + "\""
  }

  private static func escaped(_ codeUnits: [UInt16]) -> String {
    var result = ""
    for codeUnit in codeUnits {
      if codeUnit >= 0x20 && codeUnit < 0x7F && codeUnit != 0x22 && codeUnit != 0x5C {
        result.unicodeScalars.append(Unicode.Scalar(UInt8(codeUnit)))
      } else {
        let digits = String(codeUnit, radix: 16, uppercase: true)
        result += "\\u" + String(repeating: "0", count: 4 - digits.count) + digits
      }
    }
    return result
  }
}
