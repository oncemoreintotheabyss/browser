import JSHeap
import JSInterpreter
import Testing

/// `yield*` in an async generator (ECMA-262 section 15.5.5).
@Suite struct AsyncYieldDelegateTests {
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
      """
      async function* inner() { yield 1; yield 2; return 'r' }
      async function* outer() { log.push(yield* inner()) }
      (async () => { for await (const v of outer()) log.push(v) })()
      """,
      "1,2,r"
    ),
    (
      """
      async function* outer() { yield* [Promise.resolve('a'), 'b'] }
      (async () => { for await (const v of outer()) log.push(v) })()
      """,
      "a,b"
    ),
    (
      """
      async function* inner() { try { yield 1 } finally { log.push('inner done') } }
      async function* outer() { yield* inner() }
      const it = outer();
      it.next().then(() => it.return('stop')).then((r) => log.push(r.value, r.done))
      """,
      "inner done,stop,true"
    ),
    (
      """
      async function* inner() { try { yield 1 } catch (e) { yield 'caught ' + e } }
      async function* outer() { yield* inner() }
      const it = outer();
      it.next().then(() => it.throw('boom')).then((r) => log.push(r.value))
      """,
      "caught boom"
    ),
    (
      """
      const sync = { [Symbol.iterator]() { return this },
        next() { return { value: 1, done: false } },
        return() { log.push('closed'); return {} } };
      async function* outer() { yield* sync }
      const it = outer();
      it.next().then(() => it.throw('boom')).catch((e) => log.push(e.constructor.name))
      """,
      "closed,TypeError"
    ),
    (
      """
      const inner = { [Symbol.asyncIterator]() { return this },
        next() { return { value: 1, done: false } },
        return() { log.push('closed'); return {} } };
      async function* outer() { yield* inner }
      const it = outer();
      it.next().then(() => it.throw('boom')).catch((e) => log.push(e.constructor.name))
      """,
      "closed,TypeError"
    ),
  ])
  func yieldDelegateInAsyncGenerators(_ setup: String, _ expected: String) {
    #expect(logAfterJobs(setup) == expected)
  }
}
