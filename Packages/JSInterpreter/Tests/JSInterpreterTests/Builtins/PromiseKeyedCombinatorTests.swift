import JSInterpreter
import Testing

/// Promise.allKeyed and allSettledKeyed (the await dictionary proposal).
@Suite struct PromiseKeyedCombinatorTests {
  /// Runs `setup`, then every pending job, then shows `result`.
  func evaluateAfterJobs(_ setup: String, _ result: String) -> String {
    var runtime = JSRuntime()
    _ = evaluate(setup, in: &runtime)
    do {
      try runtime.runPendingJobs()
    } catch {
      return "Uncaught \(runtime.display(error.value))"
    }
    return evaluate(result, in: &runtime)
  }

  @Test func allKeyedFulfillsWithAnObjectOfTheSameKeys() {
    let setup = """
      globalThis.log = [];
      Promise.allKeyed({ b: Promise.resolve(1), a: 2 }).then((v) =>
        log.push(Object.getPrototypeOf(v) + ':' + Object.keys(v).join() + ':' + v.b + v.a));
      Promise.allKeyed({ a: 1, b: Promise.reject(3) }).catch((r) => log.push('r' + r));
      Promise.allKeyed(1).catch((r) => log.push(r.name));
      """
    #expect(evaluateAfterJobs(setup, "log.join(';')") == "TypeError;null:b,a:12;r3")
  }

  @Test func allSettledKeyedDescribesEachOutcome() {
    let setup = """
      globalThis.log = [];
      Promise.allSettledKeyed({ a: 1, b: Promise.reject(2) }).then((v) =>
        log.push(v.a.status + v.a.value + v.b.status + v.b.reason));
      """
    #expect(evaluateAfterJobs(setup, "log.join(';')") == "fulfilled1rejected2")
  }
}
