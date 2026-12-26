import Testing

/// `object.name` sites that cache a getter found on a prototype call it with
/// the receiver as `this`, and miss whenever the lookup would now find
/// something else. Each program runs a site often enough to cache it, then
/// changes what it would find.
@Suite struct InheritedAccessorCacheTests {
  static let changes: [(source: String, expected: String)] = [
    (
      """
      class A { constructor(v) { this.v = v } get size() { return this.v } }
      [new A(1), new A(2), new A(3)].map(o => o.size)
      """,
      "[1, 2, 3]"
    ),
    (
      """
      class A { get size() { return 'a' } } const o = new A(); const seen = []
      for (let i = 0; i < 3; i++) {
        if (i === 2) Object.defineProperty(A.prototype, 'size', { get() { return 'b' } })
        seen.push(o.size)
      }
      seen
      """,
      "['a', 'a', 'b']"
    ),
    (
      """
      class A { get size() { return 'a' } } const o = new A(); const seen = []
      for (let i = 0; i < 3; i++) {
        if (i === 2) Object.defineProperty(o, 'size', { value: 'own' })
        seen.push(o.size)
      }
      seen
      """,
      "['a', 'a', 'own']"
    ),
    (
      """
      class A { get size() { return 'a' } } const o = new A(); const seen = []
      for (let i = 0; i < 3; i++) {
        if (i === 2) Object.defineProperty(A.prototype, 'size', { value: 'data' })
        seen.push(o.size)
      }
      seen
      """,
      "['a', 'a', 'data']"
    ),
    (
      """
      class A { get size() { return 'a' } } class B extends A {} const o = new B(); const seen = []
      for (let i = 0; i < 3; i++) {
        if (i === 2) Object.defineProperty(B.prototype, 'size', { get() { return 'b' } })
        seen.push(o.size)
      }
      seen
      """,
      "['a', 'a', 'b']"
    ),
    (
      """
      const p = { set only(v) {} }; [Object.create(p), Object.create(p)].map(o => o.only)
      """,
      "[undefined, undefined]"
    ),
    (
      """
      const maps = [new Map([[1, 1]]), new Map(), new Map([[1, 1], [2, 2]])]
      maps.map(m => m.size)
      """,
      "[1, 0, 2]"
    ),
    (
      """
      class A { get size() { throw new Error('thrown') } } const seen = []
      for (const o of [new A(), new A()]) { try { o.size } catch (e) { seen.push(e.message) } }
      seen
      """,
      "['thrown', 'thrown']"
    ),
  ]

  @Test(arguments: changes)
  func cachedSitesSeeChanges(_ change: (source: String, expected: String)) {
    #expect(evaluate(change.source) == change.expected)
  }
}
