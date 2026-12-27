import JSLexer
import Testing

/// The same source text scanned under each goal symbol.
@Suite struct JSLexicalGoalTests {
  private func firstToken(of path: String, goal: JSLexicalGoal) throws -> JSTokenKind {
    var lexer = JSLexer(source: try Fixture(path: path).source(), sourceType: .script)
    return try lexer.nextToken(goal: goal).kind
  }

  @Test(arguments: [JSLexicalGoal.inputElementDiv, .inputElementTemplateTail])
  func slashIsAPunctuator(goal: JSLexicalGoal) throws {
    #expect(try firstToken(of: "Goals/slash.js", goal: goal) == .punctuator(.divideAssign))
  }

  @Test(arguments: [JSLexicalGoal.inputElementRegExp, .inputElementRegExpOrTemplateTail])
  func slashStartsARegularExpression(goal: JSLexicalGoal) throws {
    let expected = JSRegularExpressionLiteral(body: Array("=a".utf16), flags: "g")
    #expect(try firstToken(of: "Goals/slash.js", goal: goal) == .regularExpressionLiteral(expected))
  }

  @Test(arguments: [JSLexicalGoal.inputElementDiv, .inputElementRegExp])
  func rightBraceIsAPunctuator(goal: JSLexicalGoal) throws {
    #expect(try firstToken(of: "Goals/right-brace.js", goal: goal) == .punctuator(.rightBrace))
  }

  @Test(arguments: [JSLexicalGoal.inputElementTemplateTail, .inputElementRegExpOrTemplateTail])
  func rightBraceResumesATemplate(goal: JSLexicalGoal) throws {
    let text = Array(" a ".utf16)
    let expected = JSTemplateElement(position: .middle, cooked: text, raw: text)
    #expect(try firstToken(of: "Goals/right-brace.js", goal: goal) == .template(expected))
  }

  @Test func goalsSayWhatTheyAllow() {
    #expect(JSLexicalGoal.allCases.filter(\.allowsRegularExpression).count == 2)
    #expect(JSLexicalGoal.allCases.filter(\.allowsTemplateTail).count == 2)
    #expect(JSLexicalGoal.inputElementRegExpOrTemplateTail.allowsRegularExpression)
    #expect(JSLexicalGoal.inputElementRegExpOrTemplateTail.allowsTemplateTail)
    #expect(!JSLexicalGoal.inputElementDiv.allowsRegularExpression)
    #expect(!JSLexicalGoal.inputElementDiv.allowsTemplateTail)
  }
}
