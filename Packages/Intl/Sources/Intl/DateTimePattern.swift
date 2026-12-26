/// A date and time pattern in UTS 35's syntax, such as `MMM d, y 'at' h:mm a`,
/// read into its fields and the literal text between them.
///
/// UTS 35 part 4 section 8: <https://www.unicode.org/reports/tr35/tr35-dates.html#Date_Format_Patterns>
struct DateTimePattern: Hashable, Sendable {
  /// A run of one pattern letter, such as `MMM`, or literal text.
  enum Piece: Hashable, Sendable {
    case field(letter: Character, count: Int)
    case literal(String)
  }

  let pieces: [Piece]

  init(pieces: [Piece]) {
    self.pieces = pieces
  }

  init(parsing pattern: String) {
    var pieces: [Piece] = []
    var literal = ""
    var characters = pattern[...]
    while let character = characters.first {
      if character == "'" {
        literal += Self.quoted(&characters)
      } else if character.isASCII, character.isLetter {
        let count = characters.prefix { $0 == character }.count
        characters = characters.dropFirst(count)
        if !literal.isEmpty { pieces.append(.literal(literal)) }
        literal = ""
        pieces.append(.field(letter: character, count: count))
      } else {
        literal.append(character)
        characters = characters.dropFirst()
      }
    }
    if !literal.isEmpty { pieces.append(.literal(literal)) }
    self.pieces = pieces
  }

  /// The text a quote begins, up to its closing quote, with `''` for one
  /// apostrophe, inside or outside quotes; consumes it.
  private static func quoted(_ characters: inout Substring) -> String {
    characters = characters.dropFirst()
    if characters.first == "'" {
      characters = characters.dropFirst()
      return "'"
    }
    var text = ""
    while let character = characters.first {
      characters = characters.dropFirst()
      if character != "'" {
        text.append(character)
      } else if characters.first == "'" {
        text.append("'")
        characters = characters.dropFirst()
      } else {
        break
      }
    }
    return text
  }

  /// The letters of the pattern's fields, in order.
  var fieldLetters: [Character] {
    pieces.compactMap { piece in
      if case .field(let letter, _) = piece { return letter }
      return nil
    }
  }

  /// The pattern written back in UTS 35's syntax, with each field's letter
  /// passed through `replacing`.
  func written(replacing replace: (Character) -> Character = { $0 }) -> String {
    pieces.map { piece in
      switch piece {
      case .field(let letter, let count): String(repeating: replace(letter), count: count)
      case .literal(let text): Self.quotedLiteral(text)
      }
    }.joined()
  }

  /// A literal in quotes where it has letters or quotes.
  static func quotedLiteral(_ text: String) -> String {
    guard text.contains(where: { $0 == "'" || ($0.isASCII && $0.isLetter) }) else { return text }
    return "'" + text.replacing("'", with: "''") + "'"
  }
}
