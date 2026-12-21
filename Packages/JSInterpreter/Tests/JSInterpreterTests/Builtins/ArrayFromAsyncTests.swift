import JSInterpreter
import Testing

/// Array.fromAsync (ECMA-262 section 23.1.2.2): its promise settles once
/// the jobs have run.
@Suite struct ArrayFromAsyncTests {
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

  @Test(arguments: [
    ("typeof Array.fromAsync", "function"),
    ("Array.fromAsync.length", "1"),
    ("Array.fromAsync([]) instanceof Promise", "true"),
  ])
  func shape(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }

  @Test(arguments: [
    ("Array.fromAsync([1, Promise.resolve(2), 3])", "1,2,3"),
    ("Array.fromAsync({ length: 2, 0: 'a', 1: Promise.resolve('b') })", "a,b"),
    ("Array.fromAsync([1, 2], (v, i) => Promise.resolve(v * 10 + i))", "10,21"),
    (
      "Array.fromAsync({ async *[Symbol.asyncIterator]() { yield 1; yield 2; } }, (v) => v + 1)",
      "2,3"
    ),
  ])
  func fulfills(_ source: String, _ expected: String) {
    let setup = "globalThis.out = 'pending'; \(source).then((a) => { out = a.join(); });"
    #expect(evaluateAfterJobs(setup, "out") == expected)
  }

  @Test(arguments: [
    ("Array.fromAsync([], 5)", "TypeError"),
    ("Array.fromAsync(null)", "TypeError"),
    ("Array.fromAsync([Promise.reject(new RangeError())])", "RangeError"),
  ])
  func rejects(_ source: String, _ expected: String) {
    let setup = "globalThis.out = 'pending'; \(source).catch((e) => { out = e.name; });"
    #expect(evaluateAfterJobs(setup, "out") == expected)
  }

  /// A mapper that throws closes the iterator before the promise rejects.
  @Test func aThrowingMapperClosesTheIterator() {
    let setup = """
      globalThis.log = [];
      var iterable = {
        [Symbol.iterator]() {
          return { next() { return { value: 1, done: false }; },
                   return() { log.push('closed'); return {}; } };
        },
      };
      Array.fromAsync(iterable, () => { throw 'boom'; }).catch((e) => log.push(e));
      """
    #expect(evaluateAfterJobs(setup, "log.join()") == "closed,boom")
  }
}
