import CSSParser

/// The JSON that css-parsing-tests uses for parser results, as its README
/// describes under "Result representation".
enum ParsingTestsValue {
  /// - Parameter errors: The parse errors of the parser that produced
  ///   `values`. The suite writes a string or URL that the end of the input
  ///   cut short as the token followed by an error item.
  static func json(_ values: [CSSComponentValue], errors: [CSSParseError]) -> [JSONValue] {
    values.flatMap { value -> [JSONValue] in
      let item = json(value, errors: errors)
      guard case .token(let token) = value else { return [item] }
      let errorsAtEnd = errors.filter { $0.offset == token.sourceRange.upperBound }
      return [item] + errorsAtEnd.compactMap { endOfFileErrors[$0.kind] }
    }
  }

  static func json(_ value: CSSComponentValue, errors: [CSSParseError] = []) -> JSONValue {
    switch value {
    case .block(let block):
      .array([.string(brackets[block.kind] ?? "?")] + json(block.value, errors: errors))
    case .function(let function):
      .array(["function", .string(function.name)] + json(function.value, errors: errors))
    case .token(let token):
      fixed[token.kind] ?? named(token.kind) ?? numeric(token.kind) ?? "unknown"
    }
  }

  private static let endOfFileErrors: [CSSParseError.Kind: JSONValue] = [
    .endOfFileInString: ["error", "eof-in-string"],
    .endOfFileInURL: ["error", "eof-in-url"],
  ]

  /// The suite gives each number its source text as well as its value. The
  /// tokenizer does not keep that text, so it is dropped from what the suite
  /// expects before comparing.
  static func withoutNumberRepresentations(_ value: JSONValue) -> JSONValue {
    guard case .array(var items) = value else { return value }
    if let first = items.first, numericNames.contains(first), items.count >= 4 {
      items.remove(at: 1)
    }
    return .array(items.map(withoutNumberRepresentations))
  }

  private static let numericNames: [JSONValue] = ["number", "percentage", "dimension"]

  private static let brackets: [CSSSimpleBlock.Kind: String] = [
    .curlyBracket: "{}",
    .parenthesis: "()",
    .squareBracket: "[]",
  ]

  /// The tokens that carry no value.
  private static let fixed: [CSSToken.Kind: JSONValue] = [
    .badString: ["error", "bad-string"],
    .badURL: ["error", "bad-url"],
    .cdc: "-->",
    .cdo: "<!--",
    .colon: ":",
    .comma: ",",
    .rightCurlyBracket: ["error", "}"],
    .rightParenthesis: ["error", ")"],
    .rightSquareBracket: ["error", "]"],
    .semicolon: ";",
    .whitespace: " ",
  ]

  /// The tokens whose value is text or code points.
  private static func named(_ kind: CSSToken.Kind) -> JSONValue? {
    switch kind {
    case .atKeyword(let name): ["at-keyword", .string(name)]
    case .delimiter(let scalar): .string(String(scalar))
    case .hash(let name, let isID): ["hash", .string(name), isID ? "id" : "unrestricted"]
    case .identifier(let name): ["ident", .string(name)]
    case .string(let value): ["string", .string(value)]
    case .url(let value): ["url", .string(value)]
    case .unicodeRange(let start, let end):
      ["unicode-range", .number(Double(start)), .number(Double(end))]
    default: nil
    }
  }

  /// The tokens whose value is a number.
  private static func numeric(_ kind: CSSToken.Kind) -> JSONValue? {
    switch kind {
    case .number(let number):
      ["number", .number(number.value), type(of: number)]
    case .percentage(let number):
      ["percentage", .number(number.value), type(of: number)]
    case .dimension(let number, let unit):
      ["dimension", .number(number.value), type(of: number), .string(unit)]
    default: nil
    }
  }

  private static func type(of number: CSSNumericValue) -> JSONValue {
    number.isInteger ? "integer" : "number"
  }
}
