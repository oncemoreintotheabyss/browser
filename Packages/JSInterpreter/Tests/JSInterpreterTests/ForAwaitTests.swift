import JSHeap
import JSInterpreter
import Testing

/// `for await` (ECMA-262 section 14.7.5) and %AsyncFromSyncIteratorPrototype%
/// (27.1.6).
@Suite struct ForAwaitTests {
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
      "(async () => { for await (const v of [1, Promise.resolve(2), 3]) log.push(v) })()",
      "1,2,3"
    ),
    (
      """
      async function* g() { yield 'a'; yield 'b' }
      (async () => { for await (const v of g()) log.push(v) })()
      """,
      "a,b"
    ),
    (
      """
      const it = { [Symbol.asyncIterator]() { return this }, i: 0,
        next() { return Promise.resolve({ value: this.i++, done: this.i > 3 }) },
        return() { log.push('closed'); return {} } };
      (async () => { for await (const v of it) { log.push(v); if (v === 1) break } })()
      """,
      "0,1,closed"
    ),
    (
      """
      const it = { [Symbol.iterator]() { return this },
        next() { return { value: 1, done: false } },
        return() { log.push('closed'); return {} } };
      (async () => { for await (const v of it) throw 'stop' })().catch((e) => log.push(e))
      """,
      "closed,stop"
    ),
    (
      """
      (async () => { for await (const v of [Promise.reject('no')]) log.push(v) })()
        .catch((e) => log.push('rejected ' + e))
      """,
      "rejected no"
    ),
    (
      """
      async function f() { for await (const [a, b] of [[1, 2]]) return a + b }
      f().then((v) => log.push(v))
      """,
      "3"
    ),
  ])
  func forAwaitIterates(_ setup: String, _ expected: String) {
    #expect(logAfterJobs(setup) == expected)
  }

  @Test func forAwaitSurvivesCollection() {
    let setup = """
      (async () => {
        for await (const v of [{ text: 'a' }, Promise.resolve({ text: 'b' })]) log.push(v.text)
      })()
      """
    #expect(logAfterJobs(setup, policy: .stress) == "a,b")
  }
}
