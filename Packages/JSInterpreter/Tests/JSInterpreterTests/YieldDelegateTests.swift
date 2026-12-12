import Testing

/// `yield*` (ECMA-262 section 15.5.5).
@Suite struct YieldDelegateTests {
  @Test(
    arguments: [
      ("function* g() { yield* [1, 2]; yield 3 } [...g()].join()", "1,2,3"),
      (
        "function* i() { yield 1; return 9 } function* g() { var r = yield* i(); yield r } [...g()].join()",
        "1,9"
      ),
      (
        "var inner = { [Symbol.iterator]() { return this }, next(v) { return { value: v, done: false } } };"
          + " function* g() { yield* inner } var it = g(); it.next(1); it.next(2).value",
        "2"
      ),
      (
        "var r = { value: 1, done: false }; var inner = { [Symbol.iterator]() { return this }, next() { return r } };"
          + " function* g() { yield* inner } g().next() === r",
        "true"
      ),
      (
        "function* i() { try { yield 1 } catch (e) { yield 'caught ' + e } } function* g() { yield* i() }"
          + " var it = g(); it.next(); it.throw('x').value",
        "caught x"
      ),
      (
        "var log = []; function* i() { try { yield 1 } finally { log.push('inner') } }"
          + " function* g() { try { yield* i() } finally { log.push('outer') } }"
          + " var it = g(); it.next(); var r = it.return(5); log.join() + ':' + r.value + r.done",
        "inner,outer:5true"
      ),
      (
        "var inner = { [Symbol.iterator]() { return this }, next() { return { done: false } }, return: undefined };"
          + " function* g() { yield* inner } var it = g(); it.next(); var r = it.throw(1)",
        "Uncaught TypeError: The iterator does not provide a 'throw' method"
      ),
      (
        "var inner = { [Symbol.iterator]() { return this }, next() { return 1 } };"
          + " function* g() { yield* inner } g().next()",
        "Uncaught TypeError: Iterator result 1 is not an object"
      ),
    ] as [(String, String)])
  func yieldDelegate(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }
}
