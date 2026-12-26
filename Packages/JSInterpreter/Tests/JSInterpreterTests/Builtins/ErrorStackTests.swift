import JSInterpreter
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

  @Test func aBuiltInBetweenFramesShowsAsNativeCode() {
    let source = """
      function callback() { throw new Error('x'); }
      try { [1].forEach(callback) } catch (error) { error.stack }
      """
    #expect(evaluate(source) == "callback@:1:29\nforEach@[native code]\nglobal code@:2:7")
  }

  @Test func anErrorABuiltInThrowsShowsTheBuiltIn() {
    let source = "try { [1].forEach(null) } catch (error) { error.stack }"
    #expect(evaluate(source) == "forEach@[native code]\nglobal code@:1:7")
  }

  @Test func aBuiltInReachedThroughAGetterShowsWhereTheGetterRan() {
    let source = """
      const holder = {};
      Object.defineProperty(holder, 'each', { get: Array.prototype.forEach });
      [].map(Math.abs);
      try { holder.each } catch (error) { error.stack }
      """
    #expect(evaluate(source) == "forEach@[native code]\nglobal code@:4:7")
  }

  @Test func theErrorConstructorIsNotAFrame() {
    let source = "Reflect.construct(Error, []).stack"
    #expect(evaluate(source) == "construct@[native code]\nglobal code@:1:1")
  }

  @Test func anAnonymousFunctionHasAnEmptyName() {
    let source = "(() => new TypeError())().stack"
    #expect(evaluate(source) == "@:1:8\nglobal code@:1:1")
  }

  @Test func anAggregateErrorABuiltInMakesShowsTheBuiltIn() throws {
    var runtime = JSRuntime()
    _ = evaluate("var stack; Promise.any([]).catch(error => { stack = error.stack })", in: &runtime)
    try runtime.runPendingJobs()
    #expect(evaluate("stack", in: &runtime) == "any@[native code]\nglobal code@:1:12")
  }

  @Test func aSuppressedErrorABuiltInMakesShowsTheBuiltIn() {
    let source = """
      const stack = new DisposableStack()
      stack.defer(() => { throw 1 }); stack.defer(() => { throw 2 })
      try { stack.dispose() } catch (error) { error.stack }
      """
    #expect(evaluate(source) == "dispose@[native code]\nglobal code@:3:7")
  }
}
