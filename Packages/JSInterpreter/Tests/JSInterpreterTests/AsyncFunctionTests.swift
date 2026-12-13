import JSHeap
import JSInterpreter
import Testing

/// Async functions (ECMA-262 section 27.7) and `await` (15.8).
@Suite struct AsyncFunctionTests {
  /// Runs `setup`, then every pending job, then shows `result`.
  func evaluateAfterJobs(
    _ setup: String, _ result: String, policy: CollectionPolicy = .standard
  ) -> String {
    var runtime = JSRuntime(policy: policy)
    let setupResult = evaluate(setup, in: &runtime)
    if setupResult.hasPrefix("Uncaught") || setupResult.hasPrefix("Unsupported") {
      return setupResult
    }
    do {
      try runtime.runPendingJobs()
    } catch {
      return "Uncaught \(runtime.display(error.value))"
    }
    return evaluate(result, in: &runtime)
  }

  @Test(arguments: [
    ("async function f() {} f() instanceof Promise", "true"),
    ("async function f() {} typeof f.prototype", "undefined"),
    ("async function f() {} try { new f() } catch (e) { e instanceof TypeError }", "true"),
    (
      "async function f() {} Object.getPrototypeOf(f) === Object.getPrototypeOf(async function () {})",
      "true"
    ),
    (
      "Object.prototype.toString.call(Object.getPrototypeOf(async function () {}))",
      "[object AsyncFunction]"
    ),
    (
      "const AsyncFunction = (async function () {}).constructor; AsyncFunction.name",
      "AsyncFunction"
    ),
  ])
  func asyncFunctionObjects(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }

  /// Each function `f` is called, and what its promise settles with shown.
  @Test(arguments: [
    ("async function f() { return 1 }", "1"),
    ("async function f() { const v = await Promise.resolve(41); return v + 1 }", "42"),
    ("async function f() { throw 7 }", "rejected 7"),
    ("async function f() { try { await Promise.reject(3) } catch (e) { return e * 2 } }", "6"),
    ("async function f(a = (() => { throw 5 })()) {}", "rejected 5"),
    ("async function f() { let s = 0; for (let i = 0; i < 3; i++) s += await i; return s }", "3"),
    ("const f = async function named() { return await named.name }", "named"),
    ("const f = async (a) => a ?? await 'arrow'", "arrow"),
    (
      "const o = { async m() { return await this.v }, v: 'method' }; const f = () => o.m()",
      "method"
    ),
    ("async function f() { return { then(resolve) { resolve('thenable') } } }", "thenable"),
  ])
  func awaitResumesTheFunction(_ function: String, _ expected: String) {
    let setup =
      function
      + "; f().then((v) => { globalThis.r = v }, (e) => { globalThis.r = 'rejected ' + e })"
    #expect(evaluateAfterJobs(setup, "r") == expected)
  }

  @Test(arguments: [
    (
      "async function f() { log.push('a'); await 0; log.push('c') } f(); log.push('b')",
      "a,b,c"
    ),
    (
      "async function f() { try { await 1; return 'done' } finally { log.push('finally') } } "
        + "f().then((v) => log.push(v))",
      "finally,done"
    ),
  ])
  func awaitRunsTheRestLater(_ setup: String, _ expected: String) {
    #expect(evaluateAfterJobs("globalThis.log = []; " + setup, "log.join()") == expected)
  }

  @Test func dynamicAsyncFunctions() {
    let setup = """
      const AsyncFunction = (async function () {}).constructor;
      new AsyncFunction('a', 'return await a')(9).then((v) => { globalThis.r = v })
      """
    #expect(evaluateAfterJobs(setup, "r") == "9")
  }

  @Test func suspendedFramesSurviveCollection() {
    let setup = """
      globalThis.all = '';
      async function words() {
        const kept = { text: 'kept' };
        for (let i = 0; i < 20; i++) all += (await kept.text + i).length;
      }
      words()
      """
    #expect(
      evaluateAfterJobs(setup, "all", policy: .stress) == "55555555556666666666")
  }
}
