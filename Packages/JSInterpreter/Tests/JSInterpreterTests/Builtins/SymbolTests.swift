import Testing

/// Symbol objects and the global symbol registry (ECMA-262 section 20.4).
@Suite struct SymbolTests {
  @Test(arguments: [
    ("Symbol.for('a') === Symbol.for('a')", "true"),
    ("Symbol.keyFor(Symbol.for('a'))", "a"),
    ("Symbol.keyFor(Symbol('a'))", "undefined"),
    ("Symbol('d').description", "d"),
    ("Symbol().description", "undefined"),
    ("String(Symbol('x'))", "Symbol(x)"),
    ("typeof Symbol.species", "symbol"),
    ("try { new Symbol() } catch (e) { e instanceof TypeError }", "true"),
  ])
  func symbols(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }
}
