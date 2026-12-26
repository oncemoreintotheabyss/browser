import Testing

/// `object.name` sites that cache a property found on a prototype, or on
/// String.prototype for a string, must miss whenever the lookup would now
/// find something else. Each program runs a site often enough to cache it,
/// then changes what it would find.
@Suite struct InheritedPropertyCacheTests {
  static let changes: [(source: String, expected: String)] = [
    (
      """
      class A { m() { return 'a' } } const o = new A(); const seen = []
      for (let i = 0; i < 3; i++) { if (i === 2) o.m = () => 'own'; seen.push(o.m()) } seen
      """,
      "['a', 'a', 'own']"
    ),
    (
      """
      class A { m() { return 'a' } } const o = new A(); const seen = []
      for (let i = 0; i < 3; i++) { if (i === 2) A.prototype.m = () => 'new'; seen.push(o.m()) }
      seen
      """,
      "['a', 'a', 'new']"
    ),
    (
      """
      class A { m() { return 'a' } } class B extends A {} const o = new B(); const seen = []
      for (let i = 0; i < 3; i++) { if (i === 2) B.prototype.m = () => 'b'; seen.push(o.m()) }
      seen
      """,
      "['a', 'a', 'b']"
    ),
    (
      """
      const p = { m() { return 'p' } }, q = { m() { return 'q' } }; const o = Object.create(p)
      const seen = []
      for (let i = 0; i < 3; i++) { if (i === 2) Object.setPrototypeOf(o, q); seen.push(o.m()) }
      seen
      """,
      "['p', 'p', 'q']"
    ),
    (
      """
      const p = { v: 1 }; const o = Object.create(p); const seen = []
      for (let i = 0; i < 3; i++) {
        if (i === 2) Object.defineProperty(p, 'v', { get() { return 9 } })
        seen.push(o.v)
      }
      seen
      """,
      "[1, 1, 9]"
    ),
    (
      """
      const p = { v: 1 }; [Object.create(p), Object.create(p), Object.create(null)].map(o => o.v)
      """,
      "[1, 1, undefined]"
    ),
    (
      """
      const seen = []
      for (let i = 0; i < 3; i++) {
        if (i === 2) String.prototype.at = () => 'patched'; seen.push('xy'.at(0))
      }
      seen
      """,
      "['x', 'x', 'patched']"
    ),
    ("[String.prototype, 'abc', String.prototype, 'de'].map(s => s.length)", "[0, 3, 0, 2]"),
    (
      "['abc', { slice: 'own' }, 'de'].map(s => typeof s.slice)",
      "['function', 'string', 'function']"
    ),
  ]

  @Test(arguments: changes)
  func cachedSitesSeeChanges(_ change: (source: String, expected: String)) {
    #expect(evaluate(change.source) == change.expected)
  }

  @Test func assigningANameAnInstanceInheritsMakesItOwn() {
    let source = """
      class A { m() { return 'a' } } const o = new A(), other = new A(); const seen = []
      for (let i = 0; i < 2; i++) seen.push(o.m())
      o.m = 'own'; seen.push(o.m, other.m(), A.prototype.m === other.m); seen
      """
    #expect(evaluate(source) == "['a', 'a', 'own', 'a', true]")
  }
}
