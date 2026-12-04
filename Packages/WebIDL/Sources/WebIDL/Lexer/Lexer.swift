/// Splits an IDL source text into terminal symbols, dropping whitespace and comments.
///
/// At each position it takes the longest match among the grammar's regular expressions and its
/// literal terminal symbols; on a tie, the literal terminal symbol wins.
/// https://webidl.spec.whatwg.org/#idl-grammar
public struct Lexer: Sendable {
  private let scalars: [Unicode.Scalar]
  private let sourceName: String

  public init(source: String, sourceName: String) {
    self.scalars = Array(source.unicodeScalars)
    self.sourceName = sourceName
  }

  /// Every token in the source, ending with a `.endOfFile` token. Never fails: the `other`
  /// expression matches any single scalar that nothing else matches.
  public func tokens() -> [Token] {
    var tokens: [Token] = []
    var index = 0
    var line = 1
    var column = 1
    while index < scalars.count {
      let (kind, length) = longestMatch(at: index)
      if let kind {
        let text = String(String.UnicodeScalarView(scalars[index..<index + length]))
        let location = SourceLocation(sourceName: sourceName, line: line, column: column)
        tokens.append(Token(kind: kind, text: text, location: location))
      }
      for scalar in scalars[index..<index + length] {
        if scalar == "\n" {
          line += 1
          column = 1
        } else {
          column += 1
        }
      }
      index += length
    }
    let end = SourceLocation(sourceName: sourceName, line: line, column: column)
    tokens.append(Token(kind: .endOfFile, text: "", location: end))
    return tokens
  }

  /// The kind and length of the longest match at `index`, with a `nil` kind for whitespace and
  /// comments.
  private func longestMatch(at index: Int) -> (Token.Kind?, Int) {
    let matcher = LexerMatcher(scalars: scalars, start: index)
    let ignoredLength = max(matcher.whitespaceLength(), matcher.commentLength())
    let identifierLength = matcher.identifierLength()
    let candidates: [(Token.Kind?, Int)] = [
      (symbolKind(identifierLength: identifierLength, at: index), identifierLength),
      (.symbol, matcher.punctuationLength()),
      (.decimal, matcher.decimalLength()),
      (.integer, matcher.integerLength()),
      (.string, matcher.stringLength()),
      (nil, ignoredLength),
      (.other, 1),
    ]
    // The first of the longest wins, and literal terminal symbols come first.
    var best = candidates[0]
    for candidate in candidates.dropFirst() where candidate.1 > best.1 {
      best = candidate
    }
    return best
  }

  private func symbolKind(identifierLength: Int, at index: Int) -> Token.Kind {
    let text = String(String.UnicodeScalarView(scalars[index..<index + identifierLength]))
    return TerminalSymbols.words.contains(text) ? .symbol : .identifier
  }
}
