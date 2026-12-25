import CSSParser
import Infra

/// A position in a declaration's value, for matching it against a
/// property's grammar.
///
/// White space is dropped: no property here gives it meaning between
/// component values (CSS Values 4, section 2.6: "Component values are
/// specified in terms of tokens ... whitespace ... is optional"), and every
/// place where white space would matter (`#fff` vs `# fff`) is already one
/// token.
struct ValueCursor {
  private let values: [CSSComponentValue]
  var position = 0

  init(_ values: [CSSComponentValue]) {
    self.values = values.filter { !$0.isWhitespace }
  }

  /// Whether every component value has been consumed.
  var isAtEnd: Bool { position == values.count }

  /// The next component value, without consuming it.
  var next: CSSComponentValue? {
    position < values.count ? values[position] : nil
  }

  /// The component values not yet consumed.
  var remaining: ArraySlice<CSSComponentValue> {
    values[position...]
  }

  /// The component values consumed since `start`, a `position` this cursor had.
  func consumed(since start: Int) -> ArraySlice<CSSComponentValue> {
    values[start..<position]
  }

  /// Consumes and returns the next component value.
  mutating func consume() -> CSSComponentValue? {
    guard let value = next else { return nil }
    position += 1
    return value
  }

  /// The identifier that comes next, in ASCII lowercase, without consuming
  /// it.
  var nextKeyword: String? {
    if case .identifier(let name) = next?.tokenKind { name.asciiLowercased() } else { nil }
  }

  /// Consumes the next component value if it is the identifier `keyword`,
  /// compared without regard to ASCII case.
  mutating func consumeKeyword(_ keyword: String) -> Bool {
    guard nextKeyword == keyword else { return false }
    position += 1
    return true
  }

  /// Consumes the next component value if it is an identifier, and returns
  /// it in ASCII lowercase.
  mutating func consumeKeyword() -> String? {
    guard let keyword = nextKeyword else { return nil }
    position += 1
    return keyword
  }

  /// Consumes the next component value if it is a comma.
  mutating func consumeComma() -> Bool {
    guard next?.tokenKind == .comma else { return false }
    position += 1
    return true
  }

  /// Consumes the next component value if it is the delimiter `scalar`.
  mutating func consumeDelimiter(_ scalar: Unicode.Scalar) -> Bool {
    guard next?.tokenKind == .delimiter(scalar) else { return false }
    position += 1
    return true
  }

  /// Runs `parse` and keeps what it consumed only if it succeeds.
  mutating func attempt<Value>(_ parse: (inout ValueCursor) -> Value?) -> Value? {
    var copy = self
    guard let value = parse(&copy) else { return nil }
    self = copy
    return value
  }
}
