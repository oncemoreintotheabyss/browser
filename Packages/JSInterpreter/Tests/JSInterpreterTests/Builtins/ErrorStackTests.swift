import Testing

/// Error.prototype.stack: the stack trace recorded when an error is made,
/// one line per frame, innermost first, as `name@url:line:column`.
@Suite struct ErrorStackTests {
  @Test func aNewErrorRecordsEachFrame() {
    let source = """
      function inner() {
        return new Error('x');
      }
      function outer() { return inner(); }
      outer().stack
      """
    #expect(evaluate(source) == "inner@:2:10\nouter@:4:27\nglobal code@:5:1")
  }

  @Test func anErrorTheEngineThrowsRecordsWhereItWasThrown() {
    let source = """
      function broken() {
        let value = 1;
        return value.missing.property;
      }
      try { broken() } catch (error) { error.stack }
      """
    #expect(evaluate(source) == "broken@:3:10\nglobal code@:5:7")
  }

  @Test func anAnonymousFunctionHasAnEmptyName() {
    let source = "(() => new TypeError())().stack"
    #expect(evaluate(source) == "@:1:8\nglobal code@:1:1")
  }
}
