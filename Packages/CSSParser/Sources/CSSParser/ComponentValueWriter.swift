/// Writes component values out for `CSSSerialization.componentValues(_:)`,
/// remembering what it wrote last so that it can keep two tokens apart.
struct ComponentValueWriter {
  /// What section 9.1's table tells apart about a token.
  enum Piece: Equatable {
    case atKeyword
    case cdc
    case delimiter(Unicode.Scalar)
    case dimension
    case function
    case hash
    case identifier
    case number
    /// A `(`, opening a block.
    case openParenthesis
    case other
    case percentage
    case url
  }

  private(set) var output = ""
  private var previous: Piece?

  mutating func write(_ values: [CSSComponentValue]) {
    for value in values {
      switch value {
      case .token(let token):
        write(token.kind)
      case .function(let function):
        emit(CSSSerialization.identifier(function.name) + "(", as: .function)
        write(function.value)
        emit(")", as: .other)
      case .block(let block):
        switch block.kind {
        case .curlyBracket: emit("{", as: .other)
        case .parenthesis: emit("(", as: .openParenthesis)
        case .squareBracket: emit("[", as: .other)
        }
        write(block.value)
        switch block.kind {
        case .curlyBracket: emit("}", as: .other)
        case .parenthesis: emit(")", as: .other)
        case .squareBracket: emit("]", as: .other)
        }
      }
    }
  }

  private mutating func write(_ kind: CSSToken.Kind) {
    let (text, piece) = Self.text(of: kind)
    emit(text, as: piece)
  }

  private mutating func emit(_ text: String, as piece: Piece) {
    if let previous, Self.needsComment(between: previous, and: piece) {
      output += "/**/"
    }
    output += text
    previous = piece
  }

  /// A token's text. The two bad tokens, which no valid value holds, are
  /// written as text that tokenizes back to them.
  private static func text(of kind: CSSToken.Kind) -> (String, Piece) {
    switch kind {
    case .atKeyword(let name): ("@" + CSSSerialization.identifier(name), .atKeyword)
    case .badString: ("\"\n", .other)
    case .badURL: ("url(()", .url)
    case .cdc: ("-->", .cdc)
    case .cdo: ("<!--", .other)
    case .colon: (":", .other)
    case .comma: (",", .other)
    case .delimiter(let scalar): (scalar == "\\" ? "\\\n" : String(scalar), .delimiter(scalar))
    case .dimension(let value, let unit):
      (CSSSerialization.number(value) + CSSSerialization.unit(unit), .dimension)
    case .endOfFile: ("", .other)
    case .function(let name): (CSSSerialization.identifier(name) + "(", .function)
    case .hash(let name, let isID):
      ("#" + (isID ? CSSSerialization.identifier(name) : CSSSerialization.name(name)), .hash)
    case .identifier(let name): (CSSSerialization.identifier(name), .identifier)
    case .leftCurlyBracket: ("{", .other)
    case .leftParenthesis: ("(", .openParenthesis)
    case .leftSquareBracket: ("[", .other)
    case .number(let value): (CSSSerialization.number(value), .number)
    case .percentage(let value): (CSSSerialization.number(value) + "%", .percentage)
    case .rightCurlyBracket: ("}", .other)
    case .rightParenthesis: (")", .other)
    case .rightSquareBracket: ("]", .other)
    case .semicolon: (";", .other)
    case .string(let value): (CSSSerialization.string(value), .other)
    case .unicodeRange(let start, let end): (unicodeRange(start: start, end: end), .other)
    case .url(let value): (CSSSerialization.url(value), .url)
    case .whitespace: (" ", .other)
    }
  }

  private static func unicodeRange(start: UInt32, end: UInt32) -> String {
    let first = "U+" + String(start, radix: 16, uppercase: true)
    return end == start ? first : first + "-" + String(end, radix: 16, uppercase: true)
  }

  /// Section 9.1: whether an empty comment must go between `first` and
  /// `second` for them to tokenize as two tokens again.
  static func needsComment(between first: Piece, and second: Piece) -> Bool {
    let wordLike: [Piece] = [.identifier, .function, .url, .number, .percentage, .dimension]
    switch first {
    case .identifier:
      return wordLike.contains(second)
        || [.delimiter("-"), .cdc, .openParenthesis].contains(second)
    case .atKeyword, .hash, .dimension:
      return wordLike.contains(second) || [.delimiter("-"), .cdc].contains(second)
    case .delimiter("#"):
      return wordLike.contains(second) || second == .delimiter("-")
    case .delimiter("-"):
      return wordLike.contains(second)
    case .number:
      return wordLike.contains(second) || second == .delimiter("%")
    case .delimiter("@"):
      return [.identifier, .function, .url, .delimiter("-")].contains(second)
    case .delimiter("."), .delimiter("+"):
      return [.number, .percentage, .dimension].contains(second)
    case .delimiter("/"):
      return second == .delimiter("*")
    default:
      return false
    }
  }
}
