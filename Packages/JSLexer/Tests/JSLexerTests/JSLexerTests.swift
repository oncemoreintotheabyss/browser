import JSLexer
import Testing

/// How the lexer behaves as a value the parser drives, apart from what any one token looks like.
@Suite struct JSLexerTests {
  @Test func endOfFileIsReturnedAgainAndAgain() throws {
    var lexer = JSLexer(
      source: try Fixture(path: "Comments/hashbang.js").source(), sourceType: .script)
    #expect(try lexer.nextToken(goal: .inputElementRegExp).kind == .punctuator(.semicolon))
    let end = try lexer.nextToken(goal: .inputElementRegExp)
    #expect(end.kind == .endOfFile)
    let again = try lexer.nextToken(goal: .inputElementRegExp)
    #expect(again.kind == .endOfFile)
    #expect(again.start == end.start)
  }

  @Test func tokenRangeCoversTheTokenOnly() throws {
    var lexer = JSLexer(
      source: try Fixture(path: "Punctuators/longest-match.js").source(), sourceType: .script)
    let first = try lexer.nextToken(goal: .inputElementDiv)
    let second = try lexer.nextToken(goal: .inputElementDiv)
    #expect(first.utf8Range == 0..<4)
    #expect(second.utf8Range == 4..<7)
    #expect(lexer.position == JSSourcePosition(utf8Offset: 7, line: 1, utf8Column: 7))
  }

  @Test func errorLeavesTheLexerWhereItWas() throws {
    let source = try Fixture(path: "WhiteSpace/next-line-is-not-white-space.js").source()
    var lexer = JSLexer(source: source, sourceType: .script)
    _ = try lexer.nextToken(goal: .inputElementRegExp)
    let before = lexer.position
    #expect(throws: JSLexicalError(kind: .unexpectedCharacter, position: before)) {
      try lexer.nextToken(goal: .inputElementRegExp)
    }
    #expect(lexer.position == before)
  }

  @Test func copyScansIndependently() throws {
    var lexer = JSLexer(
      source: try Fixture(path: "Punctuators/division.js").source(), sourceType: .script)
    var lookahead = lexer
    _ = try lookahead.nextToken(goal: .inputElementDiv)
    #expect(lexer.position.utf8Offset == 0)
    #expect(try lexer.nextToken(goal: .inputElementDiv).kind == .punctuator(.rightParenthesis))
  }
}
