import JSInterpreter
import Testing

/// Array objects (ECMA-262 section 23.1).
@Suite struct ArrayTests {
  /// Array.prototype.push (23.1.3.23) on an array-like past the largest array
  /// index uses a string key (ToString of the index), not a wrapped index.
  @Test func pushPastTheLargestArrayIndexUsesAStringKey() {
    let source = """
      const o = { length: 4294967295 }; Array.prototype.push.call(o, 'x'); o['4294967295'] + o.length
      """
    #expect(evaluate(source) == "x4294967296")
  }

  /// A built-in looping over a huge array-like stops at the step limit, the
  /// way a script's own loop does.
  @Test func joinOfAHugeArrayLikeStopsAtTheStepLimit() {
    var runtime = JSRuntime()
    runtime.stepLimit = 10_000
    let result = evaluate("Array.prototype.join.call({ length: 1e15 })", in: &runtime)
    #expect(result.hasPrefix("Uncaught"))
  }
}
