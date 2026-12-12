import Testing

/// Generators (ECMA-262 section 27.5) and `yield` (15.5.5).
@Suite struct GeneratorTests {
  @Test(arguments: [
    ("function* g() { yield 1; yield 2 } [...g()]", "[1, 2]"),
    (
      "function* g() { const x = yield 1; return x * 2 } const it = g(); it.next(); it.next(21).value",
      "42"
    ),
    ("function* g() { yield 1 } const it = g(); it.next(); it.next().done", "true"),
    (
      "function* g() { try { yield 1 } catch (e) { yield e + 1 } } const it = g(); it.next(); it.throw(9).value",
      "10"
    ),
    (
      "let log = ''; function* g() { try { yield 1 } finally { log = 'closed' } } "
        + "const it = g(); it.next(); it.return(5).value + log", "5closed"
    ),
    (
      "function* g() { for (let i = 0; i < 3; i++) yield i } let s = 0; for (const v of g()) s += v; s",
      "3"
    ),
    ("function* g(a, b = a * 2) { yield b } g(4).next().value", "8"),
    ("const o = { *g() { yield this.v }, v: 7 }; o.g().next().value", "7"),
    ("function* g() {} Object.getPrototypeOf(g()) === g.prototype", "true"),
    (
      "function* g() { const it = yield; } const it = g(); it.next(); it.next(); it.next().done",
      "true"
    ),
    ("function* g() { yield 1 } const [a, b] = g(); String(a) + String(b)", "1undefined"),
    (
      "const GeneratorFunction = Object.getPrototypeOf(function* () {}).constructor; "
        + "[...new GeneratorFunction('a', 'yield a; yield a * 2')(3)].join()", "3,6"
    ),
    (
      "Object.getPrototypeOf(function* () {}) === Object.getPrototypeOf(function* () {}).constructor.prototype",
      "true"
    ),
    ("function* g() { yield 1 } const it = g(); it.next(); Reflect.ownKeys(it).length", "0"),
    ("function* g() { yield* [1] } const it = g(); it.next(); Reflect.ownKeys(it).length", "0"),
  ])
  func generators(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }

  @Test func suspendedFramesSurviveCollection() {
    let source = """
      function* words() { const kept = { text: 'kept' }; for (let i = 0; i < 20; i++) yield kept.text + i }
      let all = ''; for (const word of words()) all += word.length; all
      """
    #expect(evaluate(source, policy: .stress) == "55555555556666666666")
  }
}
