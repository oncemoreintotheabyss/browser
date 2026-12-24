/// Counts the assertions of a WebAssembly script (`.wast`): its top-level commands whose keyword
/// starts with `assert_`, such as `assert_return` and `assert_invalid`. Reads the script's
/// S-expressions as the reference interpreter's lexer does, so parentheses inside strings, line
/// comments (`;;`), and nested block comments (`(;` to `;)`) do not count.
struct WastAssertionCounter {
  private let bytes: [UInt8]
  private var position = 0
  private var depth = 0
  private var count = 0

  init(source: [UInt8]) {
    bytes = source
  }

  /// How many assertions `source` has.
  static func count(in source: [UInt8]) -> Int {
    var counter = Self(source: source)
    counter.scan()
    return counter.count
  }

  private mutating func scan() {
    while position < bytes.count {
      switch (bytes[position], peek(1)) {
      case (UInt8(ascii: ";"), UInt8(ascii: ";")): skipLineComment()
      case (UInt8(ascii: "("), UInt8(ascii: ";")): skipBlockComment()
      case (UInt8(ascii: "\""), _): skipString()
      case (UInt8(ascii: "("), _): open()
      case (UInt8(ascii: ")"), _):
        depth -= 1
        position += 1
      default: position += 1
      }
    }
  }

  private mutating func open() {
    if depth == 0 && startsWith("(assert_") { count += 1 }
    depth += 1
    position += 1
  }

  private mutating func skipLineComment() {
    while position < bytes.count && bytes[position] != UInt8(ascii: "\n") { position += 1 }
  }

  /// Block comments nest.
  private mutating func skipBlockComment() {
    var nesting = 0
    repeat {
      if bytes[position] == UInt8(ascii: "("), peek(1) == UInt8(ascii: ";") {
        nesting += 1
        position += 2
      } else if bytes[position] == UInt8(ascii: ";"), peek(1) == UInt8(ascii: ")") {
        nesting -= 1
        position += 2
      } else {
        position += 1
      }
    } while nesting > 0 && position < bytes.count
  }

  /// A backslash escapes the byte after it, so `"\""` is one string.
  private mutating func skipString() {
    position += 1
    while position < bytes.count && bytes[position] != UInt8(ascii: "\"") {
      position += bytes[position] == UInt8(ascii: "\\") ? 2 : 1
    }
    position += 1
  }

  private func peek(_ offset: Int) -> UInt8? {
    position + offset < bytes.count ? bytes[position + offset] : nil
  }

  private func startsWith(_ text: String) -> Bool {
    bytes[position...].starts(with: text.utf8)
  }
}
