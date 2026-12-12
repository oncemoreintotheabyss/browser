import JSInterpreter
import Testing

/// Promise objects (ECMA-262 section 27.2) and the job queue that runs
/// their reactions.
@Suite struct PromiseTests {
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
    ("typeof Promise", "function"),
    ("Promise.length", "1"),
    ("try { Promise() } catch (e) { e instanceof TypeError }", "true"),
    ("try { new Promise(1) } catch (e) { e instanceof TypeError }", "true"),
    ("new Promise(() => {}) instanceof Promise", "true"),
    ("Object.prototype.toString.call(Promise.resolve(1))", "[object Promise]"),
    ("var p = Promise.resolve(1); Promise.resolve(p) === p", "true"),
    ("Promise[Symbol.species] === Promise", "true"),
    ("try { Promise.prototype.then.call({}) } catch (e) { e instanceof TypeError }", "true"),
  ])
  func promises(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }

  /// Reactions run as jobs, after the script, in the order they were
  /// queued.
  @Test func reactionsRunAfterTheScriptInOrder() {
    let setup = """
      globalThis.log = [];
      Promise.resolve(1).then((v) => log.push('a' + v));
      new Promise((resolve) => resolve(2)).then((v) => log.push('b' + v));
      Promise.reject(3).catch((r) => log.push('c' + r));
      log.push('sync');
      """
    #expect(evaluateAfterJobs(setup, "log.join()") == "sync,a1,b2,c3")
  }

  /// A thenable is adopted through a job of its own: `then` is called
  /// after the script, and its result passes down the chain.
  @Test func thenablesAndChainsResolveThroughJobs() {
    let setup = """
      globalThis.log = [];
      var thenable = { then(resolve) { log.push('then'); resolve(5); } };
      Promise.resolve(thenable).then((v) => v * 2).then((v) => log.push(v));
      new Promise(() => { throw 7; }).then(null, (r) => log.push('caught' + r));
      log.push('sync');
      """
    #expect(evaluateAfterJobs(setup, "log.join()") == "sync,then,caught7,10")
  }
}
