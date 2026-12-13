/// Splits a pattern string into tokens.
/// https://urlpattern.spec.whatwg.org/#tokenizing
///
/// Positions count code points, as in the standard.
struct PatternTokenizer {
  private let input: [Unicode.Scalar]
  private let policy: PatternTokenizePolicy
  private var tokens: [PatternToken] = []
  private var index = 0
  private var nextIndex = 0
  private var codePoint: Unicode.Scalar = "\0"

  init(_ input: String, policy: PatternTokenizePolicy) {
    self.input = Array(input.unicodeScalars)
    self.policy = policy
  }

  /// https://urlpattern.spec.whatwg.org/#tokenize
  func tokenize() throws(URLPatternError) -> [PatternToken] {
    var tokenizer = self
    try tokenizer.run()
    return tokenizer.tokens
  }

  private mutating func run() throws(URLPatternError) {
    while index < input.count {
      seekAndGetNextCodePoint(index)
      switch codePoint {
      case "*": addToken(.asterisk)
      case "+", "?": addToken(.otherModifier)
      case "(": try addRegexp()
      case ":": try addName()
      case "\\": try addEscapedChar()
      case "{": addToken(.open)
      case "}": addToken(.close)
      default: addToken(.char)
      }
    }
    addToken(.end, nextPosition: index, valuePosition: index)
  }

  private mutating func addEscapedChar() throws(URLPatternError) {
    if index == input.count - 1 {
      try processError(nextPosition: nextIndex, valuePosition: index)
      return
    }
    let escapedIndex = nextIndex
    getNextCodePoint()
    addToken(.escapedChar, nextPosition: nextIndex, valuePosition: escapedIndex)
  }

  private mutating func addName() throws(URLPatternError) {
    var namePosition = nextIndex
    let nameStart = namePosition
    while namePosition < input.count {
      seekAndGetNextCodePoint(namePosition)
      guard codePoint.isValidNameCodePoint(first: namePosition == nameStart) else { break }
      namePosition = nextIndex
    }
    if namePosition <= nameStart {
      try processError(nextPosition: nameStart, valuePosition: index)
      return
    }
    addToken(.name, nextPosition: namePosition, valuePosition: nameStart)
  }

  private mutating func addRegexp() throws(URLPatternError) {
    let regexpStart = nextIndex
    guard let regexpPosition = scanRegexp(from: regexpStart) else {
      try processError(nextPosition: regexpStart, valuePosition: index)
      return
    }
    let regexpLength = regexpPosition - regexpStart - 1
    if regexpLength == 0 {
      try processError(nextPosition: regexpStart, valuePosition: index)
      return
    }
    addToken(
      .regexp, nextPosition: regexpPosition, valuePosition: regexpStart, length: regexpLength)
  }

  /// Walks a regexp group to just past its closing parenthesis and returns
  /// that position, or nil where the standard processes a tokenizing error.
  private mutating func scanRegexp(from regexpStart: Int) -> Int? {
    var depth = 1
    var regexpPosition = regexpStart
    while regexpPosition < input.count {
      seekAndGetNextCodePoint(regexpPosition)
      guard codePoint.isASCII else { return nil }
      if regexpPosition == regexpStart, codePoint == "?" { return nil }
      if codePoint == "\\" {
        guard skipEscape(at: regexpPosition) else { return nil }
        regexpPosition = nextIndex
        continue
      }
      if codePoint == ")" {
        depth -= 1
        if depth == 0 {
          return nextIndex
        }
      } else if codePoint == "(" {
        depth += 1
        guard checkGroupIsNonCapturing(at: regexpPosition) else { return nil }
      }
      regexpPosition = nextIndex
    }
    return nil
  }

  /// Steps over the code point after a backslash inside a regexp group.
  private mutating func skipEscape(at regexpPosition: Int) -> Bool {
    guard regexpPosition != input.count - 1 else { return false }
    getNextCodePoint()
    return codePoint.isASCII
  }

  /// Whether a nested `(` is followed by `?`, which keeps the group from
  /// capturing.
  private mutating func checkGroupIsNonCapturing(at regexpPosition: Int) -> Bool {
    guard regexpPosition != input.count - 1 else { return false }
    let temporaryPosition = nextIndex
    getNextCodePoint()
    guard codePoint == "?" else { return false }
    nextIndex = temporaryPosition
    return true
  }

  /// https://urlpattern.spec.whatwg.org/#get-the-next-code-point
  private mutating func getNextCodePoint() {
    codePoint = input[nextIndex]
    nextIndex += 1
  }

  /// https://urlpattern.spec.whatwg.org/#seek-and-get-the-next-code-point
  private mutating func seekAndGetNextCodePoint(_ position: Int) {
    nextIndex = position
    getNextCodePoint()
  }

  /// https://urlpattern.spec.whatwg.org/#add-a-token, with the defaults of
  /// the standard's shorter forms.
  private mutating func addToken(
    _ kind: PatternToken.Kind,
    nextPosition: Int? = nil,
    valuePosition: Int? = nil,
    length: Int? = nil
  ) {
    let nextPosition = nextPosition ?? nextIndex
    let valuePosition = valuePosition ?? index
    let length = length ?? nextPosition - valuePosition
    let value = String(
      String.UnicodeScalarView(input[valuePosition..<valuePosition + length]))
    tokens.append(PatternToken(kind: kind, index: index, value: value))
    index = nextPosition
  }

  /// https://urlpattern.spec.whatwg.org/#process-a-tokenizing-error
  private mutating func processError(
    nextPosition: Int, valuePosition: Int
  ) throws(URLPatternError) {
    guard policy == .lenient else {
      throw URLPatternError("The pattern is not valid at code point \(index).")
    }
    addToken(.invalidChar, nextPosition: nextPosition, valuePosition: valuePosition)
  }
}
