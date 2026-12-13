import JSHeap
import JSInterpreter
import Testing

/// Async generators (ECMA-262 section 27.6) and their functions (27.4).
@Suite struct AsyncGeneratorTests {
  /// Runs `setup`, then every pending job, then shows `log.join()`.
  func logAfterJobs(_ setup: String, policy: CollectionPolicy = .standard) -> String {
    var runtime = JSRuntime(policy: policy)
    let setupResult = evaluate("globalThis.log = []; " + setup, in: &runtime)
    if setupResult.hasPrefix("Uncaught") || setupResult.hasPrefix("Unsupported") {
      return setupResult
    }
    do {
      try runtime.runPendingJobs()
    } catch {
      return "Uncaught \(runtime.display(error.value))"
    }
    return evaluate("log.join()", in: &runtime)
  }

  @Test(arguments: [
    (
      "async function* g() {} Object.getPrototypeOf(g) === Object.getPrototypeOf(async function* () {})",
      "true"
    ),
    (
      "Object.prototype.toString.call(Object.getPrototypeOf(async function* () {}))",
      "[object AsyncGeneratorFunction]"
    ),
    ("async function* g() {} Object.prototype.toString.call(g())", "[object AsyncGenerator]"),
    ("async function* g() {} g() instanceof g", "true"),
    ("async function* g() {} g().next() instanceof Promise", "true"),
    ("async function* g() {} try { new g() } catch (e) { e instanceof TypeError }", "true"),
    (
      "const AsyncGeneratorFunction = (async function* () {}).constructor; AsyncGeneratorFunction.name",
      "AsyncGeneratorFunction"
    ),
    (
      "const it = (async function* () {})(); it[Symbol.asyncIterator]() === it",
      "true"
    ),
  ])
  func asyncGeneratorObjects(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }

  /// Each generator `g` is driven by `drive`, which logs every result.
  @Test(arguments: [
    ("async function* g() { yield 1; yield 2 }", "1 false,2 false,undefined true"),
    (
      "async function* g() { const v = await Promise.resolve(40); yield v + 2 }",
      "42 false,undefined true,undefined true"
    ),
    (
      "async function* g() { yield Promise.resolve('awaited') }",
      "awaited false,undefined true,undefined true"
    ),
    (
      "async function* g() { return Promise.resolve('returned') }",
      "returned true,undefined true,undefined true"
    ),
    ("async function* g() { yield 1; throw 'thrown' }", "1 false,rejected thrown,undefined true"),
  ])
  func requestsSettleInOrder(_ generator: String, _ expected: String) {
    let setup = """
      \(generator);
      const it = g();
      const show = (p) => p.then((r) => log.push(r.value + ' ' + r.done), (e) => log.push('rejected ' + e));
      show(it.next()); show(it.next()); show(it.next())
      """
    #expect(logAfterJobs(setup) == expected)
  }

  static let resumptions: [(String, String)] = [
    (
      """
      async function* g() { try { yield 1 } finally { log.push('finally') } }
      const it = g();
      it.next().then(() => it.return(Promise.resolve(5))).then((r) => log.push(r.value + ' ' + r.done))
      """,
      "finally,5 true"
    ),
    (
      """
      async function* g() { try { yield 1 } catch (e) { yield 'caught ' + e } }
      const it = g(); it.next(); it.throw('x').then((r) => log.push(r.value))
      """,
      "caught x"
    ),
    (
      """
      async function* g() { log.push('never') }
      g().return(Promise.resolve('early')).then((r) => log.push(r.value + ' ' + r.done))
      """,
      "early true"
    ),
    (
      "async function* g() { log.push('never') } g().throw('early').catch((e) => log.push(e))",
      "early"
    ),
    (
      """
      async function* g() { const x = yield 1; log.push('sent ' + x) }
      const it = g(); it.next('ignored'); it.next('second')
      """,
      "sent second"
    ),
  ]

  @Test(arguments: resumptions)
  func returnAndThrow(_ setup: String, _ expected: String) {
    #expect(logAfterJobs(setup) == expected)
  }

  @Test func classAndObjectMethods() {
    let methods = """
      const o = { async *m() { yield this.v }, v: 'object' };
      class C { static async *m() { yield 'class' } }
      o.m().next().then((r) => log.push(r.value));
      C.m().next().then((r) => log.push(r.value))
      """
    #expect(logAfterJobs(methods) == "object,class")
  }

  @Test func dynamicAsyncGenerators() {
    let setup = """
      const AsyncGeneratorFunction = (async function* () {}).constructor;
      new AsyncGeneratorFunction('a', 'yield await a')(9).next().then((r) => log.push(r.value))
      """
    #expect(logAfterJobs(setup) == "9")
  }

  @Test func suspendedGeneratorsSurviveCollection() {
    let setup = """
      async function* words() {
        const kept = { text: 'kept' };
        for (let i = 0; i < 20; i++) yield (await kept.text + i).length;
      }
      (async () => {
        const it = words();
        for (let r = await it.next(); !r.done; r = await it.next()) log.push(r.value);
      })()
      """
    #expect(
      logAfterJobs(setup, policy: .stress) == "5,5,5,5,5,5,5,5,5,5,6,6,6,6,6,6,6,6,6,6")
  }
}
