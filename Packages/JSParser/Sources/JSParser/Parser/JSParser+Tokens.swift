import JSLexer

/// Moving through the tokens, and building nodes from them.
extension JSParser {
  /// The offset at which `token` starts.
  var startOffset: Int { token.start.utf8Offset }

  var isStrict: Bool { context.contains(.strict) }

  var isModule: Bool { sourceType == .module }

  var isAtEndOfFile: Bool {
    if case .endOfFile = token.kind { true } else { false }
  }

  /// Moves to the next token, scanned as if an expression had just ended. Where one may start
  /// instead, the parser rescans: see `rescan(goal:)`.
  mutating func advance() throws(JSSyntaxError) {
    previousEndOffset = token.endOffset
    lexerBeforeToken = lexer
    try scan(goal: .inputElementDiv)
  }

  /// Scans `token` again under another goal symbol: a `/` as a regular expression literal, or a `}`
  /// as the continuation of a template.
  mutating func rescan(goal: JSLexicalGoal) throws(JSSyntaxError) {
    lexer = lexerBeforeToken
    try scan(goal: goal)
  }

  private mutating func scan(goal: JSLexicalGoal) throws(JSSyntaxError) {
    do throws(JSLexicalError) {
      token = try lexer.nextToken(goal: goal)
    } catch {
      throw JSSyntaxError(lexicalError: error)
    }
  }

  /// The token after `token`, or nil if it does not scan.
  func peekToken() -> JSToken? {
    var copy = lexer
    return try? copy.nextToken(goal: .inputElementDiv)
  }

  /// The two tokens after `token`.
  func peekTwoTokens() -> (JSToken, JSToken)? {
    var copy = lexer
    guard let first = try? copy.nextToken(goal: .inputElementDiv),
      let second = try? copy.nextToken(goal: .inputElementDiv)
    else { return nil }
    return (first, second)
  }

  var punctuator: JSPunctuator? {
    if case .punctuator(let punctuator) = token.kind { punctuator } else { nil }
  }

  func isPunctuator(_ punctuator: JSPunctuator) -> Bool {
    self.punctuator == punctuator
  }

  /// The keyword `token` is, if it is written without escapes. An escaped keyword is never syntax.
  var keyword: JSKeyword? {
    guard case .identifierName(let name) = token.kind, !name.containsEscape else { return nil }
    return name.keyword
  }

  func isKeyword(_ keyword: JSKeyword) -> Bool {
    self.keyword == keyword
  }

  mutating func eat(_ punctuator: JSPunctuator) throws(JSSyntaxError) -> Bool {
    guard isPunctuator(punctuator) else { return false }
    try advance()
    return true
  }

  mutating func eatKeyword(_ keyword: JSKeyword) throws(JSSyntaxError) -> Bool {
    guard isKeyword(keyword) else { return false }
    try advance()
    return true
  }

  mutating func expect(_ punctuator: JSPunctuator) throws(JSSyntaxError) {
    guard try eat(punctuator) else { throw unexpectedToken() }
  }

  mutating func expectKeyword(_ keyword: JSKeyword) throws(JSSyntaxError) {
    guard try eatKeyword(keyword) else { throw unexpectedToken() }
  }

  /// Ends a statement: a `;`, or one of the places automatic semicolon insertion supplies it.
  mutating func consumeSemicolon() throws(JSSyntaxError) {
    if try eat(.semicolon) { return }
    guard isPunctuator(.rightBrace) || isAtEndOfFile || token.isPrecededByLineTerminator else {
      throw unexpectedToken()
    }
  }

  func syntaxError(_ message: String, at offset: Int? = nil) -> JSSyntaxError {
    JSSyntaxError(message: message, utf8Offset: offset ?? startOffset)
  }

  func unexpectedToken() -> JSSyntaxError {
    syntaxError(isAtEndOfFile ? "Unexpected end of input" : "Unexpected token")
  }

  // MARK: Nodes

  /// Adds a node that starts at `start` and ends where the last consumed token ended.
  mutating func makeNode(_ kind: JSNodeKind, from start: Int) -> JSNodeID {
    let range = JSSourceRange(start: UInt32(start), end: UInt32(previousEndOffset))
    return tree.append(JSNode(kind: kind, range: range))
  }

  func kind(of nodeID: JSNodeID) -> JSNodeKind {
    tree[nodeID].kind
  }

  func start(of nodeID: JSNodeID) -> Int {
    Int(tree[nodeID].range.start)
  }

  /// Turns the items pushed on `scratch` since `mark` into a list, and takes them off.
  mutating func finishList(from mark: Int) -> JSNodeList {
    let list = tree.appendList(scratch[mark...])
    scratch.removeSubrange(mark...)
    return list
  }

  mutating func intern(_ name: String) -> JSNameID {
    if let nameID = nameIDs[name] { return nameID }
    let nameID = tree.appendName(name)
    nameIDs[name] = nameID
    return nameID
  }

  // MARK: Cover grammar bookkeeping

  /// Throws the pending error of an object literal that can no longer become a pattern.
  func failIfCoverPending() throws(JSSyntaxError) {
    if let offset = cover.expressionErrorOffset {
      throw syntaxError("Invalid object literal: it is only valid as a pattern", at: offset)
    }
  }

  /// The expression just parsed is an operand, so it cannot become a pattern any more.
  mutating func consumeCoverOperand() throws(JSSyntaxError) {
    try failIfCoverPending()
    cover.patternErrorOffset = nil
  }
}
