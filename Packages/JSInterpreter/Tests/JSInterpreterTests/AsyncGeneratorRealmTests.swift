import JSHeap
import JSInterpreter
import Testing

/// Which realm an async generator's iterator results come from (ECMA-262 section 27.6.3):
/// the running execution context's when the request completes.
@Suite struct AsyncGeneratorRealmTests {
  /// Runs `setup` with `other` bound to a second realm's global object and `next` to this
  /// realm's AsyncGenerator.prototype.next, then every pending job, then shows `log.join()`.
  func logAfterJobs(_ setup: String) -> String {
    var runtime = JSRuntime()
    let realm = runtime.addRealm()
    runtime.defineProperty(
      "other", .object(runtime.globalObject(realm: realm)), on: runtime.globalObject())
    let prelude =
      "globalThis.log = []; "
      + "const next = Object.getPrototypeOf(async function* () {}).prototype.next; "
    let setupResult = evaluate(prelude + setup, in: &runtime)
    if setupResult.hasPrefix("Uncaught") { return setupResult }
    do {
      try runtime.runPendingJobs()
    } catch {
      return "Uncaught \(runtime.display(error.value))"
    }
    return evaluate("log.join()", in: &runtime)
  }

  /// A body that ends without awaiting completes its request in the context that resumed
  /// it, after AsyncGeneratorStart takes the generator's context off the stack.
  @Test func aBodyThatEndsAtOnceCompletesInTheCallersRealm() {
    let setup =
      "const g = other.Function('return async function* () {}')(); "
      + "next.call(g()).then(r => log.push(Object.getPrototypeOf(r) === Object.prototype))"
    #expect(logAfterJobs(setup) == "true")
  }

  /// A `yield` completes its request in the context of the await that came before it, whose
  /// closures are the generator's realm's.
  @Test func aYieldCompletesInTheGeneratorsRealm() {
    let setup =
      "const g = other.Function('return async function* () { yield 1 }')(); "
      + "next.call(g()).then(r => log.push(Object.getPrototypeOf(r) === other.Object.prototype))"
    #expect(logAfterJobs(setup) == "true")
  }
}
