import JSInterpreter
import Testing

/// Promise.all, allSettled, any, and race (ECMA-262 section 27.2.4).
@Suite struct PromiseCombinatorTests {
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

  @Test func allFulfillsWithTheValuesInOrder() {
    let setup = """
      globalThis.log = [];
      Promise.all([Promise.resolve(1), 2, new Promise((r) => r(3))]).then((v) => log.push(v.join()));
      Promise.all([]).then((v) => log.push('empty' + v.length));
      Promise.all([1, Promise.reject(4)]).catch((r) => log.push('r' + r));
      """
    #expect(evaluateAfterJobs(setup, "log.join(';')") == "empty0;1,2,3;r4")
  }

  @Test func allSettledDescribesEachOutcome() {
    let setup = """
      globalThis.log = [];
      function describe(r) { return r.status + ':' + ('value' in r ? r.value : r.reason); }
      Promise.allSettled([1, Promise.reject(2)]).then((results) => log.push(results.map(describe).join()));
      """
    #expect(evaluateAfterJobs(setup, "log.join(';')") == "fulfilled:1,rejected:2")
  }

  @Test func anyFulfillsWithTheFirstOrRejectsWithAnAggregateError() {
    let setup = """
      globalThis.log = [];
      Promise.any([Promise.reject(1), 2]).then((v) => log.push('v' + v));
      Promise.any([Promise.reject(3), Promise.reject(4)]).catch((e) => {
        log.push(e.constructor.name + ':' + e.errors.join());
      });
      Promise.any([]).catch((e) => log.push('empty' + e.errors.length));
      """
    #expect(evaluateAfterJobs(setup, "log.join(';')") == "empty0;v2;AggregateError:3,4")
  }

  @Test func raceSettlesWithTheFirst() {
    let setup = """
      globalThis.log = [];
      Promise.race([new Promise(() => {}), Promise.resolve(1)]).then((v) => log.push('v' + v));
      Promise.race([Promise.reject(2), 3]).catch((r) => log.push('r' + r));
      """
    #expect(evaluateAfterJobs(setup, "log.join(';')") == "v1;r2")
  }

  /// A throw while iterating rejects the promise, and closes the iterator
  /// unless the iterator itself threw.
  @Test func anAbruptIterationRejectsAndClosesTheIterator() {
    let setup = """
      globalThis.log = [];
      var iterable = { [Symbol.iterator]() {
        return { next() { return { value: 1, done: false }; }, return() { log.push('closed'); return {}; } };
      } };
      var Throwing = function (executor) { return new Promise(executor); };
      Throwing.resolve = function () { throw 'boom'; };
      Promise.all.call(Throwing, iterable).catch((r) => log.push('r' + r));
      Promise.all(5).catch((e) => log.push(e.constructor.name));
      """
    #expect(evaluateAfterJobs(setup, "log.join(';')") == "closed;rboom;TypeError")
  }

  @Test func trySettlesWithTheCallbacksOutcome() {
    let setup = """
      globalThis.log = [];
      Promise.try((a, b) => a + b, 1, 2).then((v) => log.push('v' + v));
      Promise.try(() => { throw 4; }).catch((r) => log.push('r' + r));
      """
    #expect(evaluateAfterJobs(setup, "log.join(';')") == "v3;r4")
  }

  @Test func withResolversHandsOverTheResolvingFunctions() {
    let setup = """
      globalThis.log = [];
      var { promise, resolve, reject } = Promise.withResolvers();
      promise.then((v) => log.push('v' + v));
      resolve(5);
      """
    #expect(evaluateAfterJobs(setup, "log.join(';')") == "v5")
  }

  @Test(arguments: [
    ("Promise.all.length", "1"),
    ("Promise.try.length", "1"),
    ("Promise.withResolvers.length", "0"),
    ("Promise.allSettled.length", "1"),
    ("Promise.any.length", "1"),
    ("Promise.race.length", "1"),
    ("try { Promise.all.call(1, []) } catch (e) { e instanceof TypeError }", "true"),
  ])
  func combinators(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }
}
