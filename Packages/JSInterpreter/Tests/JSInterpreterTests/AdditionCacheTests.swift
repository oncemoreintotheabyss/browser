import Testing

/// `object.name = value` sites that cache adding a property must add it
/// only while nothing on the receiver or its prototype chain would make the
/// write do something else. Each program runs a site often enough to cache
/// it, then changes what the write would meet.
@Suite struct AdditionCacheTests {
  static let changes: [(source: String, expected: String)] = [
    (
      """
      class P { constructor(x, y) { this.x = x; this.y = y } }
      [new P(1, 2), new P(3, 4), new P(5, 6)].map(p => Object.keys(p).join() + p.x + p.y)
      """,
      "['x,y12', 'x,y34', 'x,y56']"
    ),
    (
      """
      const seen = []
      class A { constructor() { this.x = 1 } }
      for (let i = 0; i < 3; i++) {
        if (i === 2) Object.defineProperty(A.prototype, 'x', { set(v) { seen.push('set ' + v) } })
        const a = new A(); seen.push(Object.hasOwn(a, 'x'))
      }
      seen
      """,
      "[true, true, 'set 1', false]"
    ),
    (
      """
      const seen = []
      for (let i = 0; i < 3; i++) {
        if (i === 2) Object.defineProperty(Object.prototype, 'x', { value: 0 })
        const o = {}; o.x = 1; seen.push(Object.hasOwn(o, 'x'))
      }
      seen
      """,
      "[true, true, false]"
    ),
    (
      """
      const seen = []
      for (let i = 0; i < 3; i++) {
        const o = {}; if (i === 2) Object.preventExtensions(o)
        o.x = 1; seen.push(o.x)
      }
      seen
      """,
      "[1, 1, undefined]"
    ),
    (
      """
      'use strict'
      const seen = []
      for (let i = 0; i < 3; i++) {
        const o = {}; if (i === 2) Object.freeze(o)
        try { o.x = 1; seen.push(o.x) } catch (e) { seen.push(e.name) }
      }
      seen
      """,
      "[1, 1, 'TypeError']"
    ),
    (
      "[{}, { a: 1 }, {}, { a: 2 }].map(o => { o.x = 1; return Object.keys(o).join() })",
      "['x', 'a,x', 'x', 'a,x']"
    ),
    (
      """
      const seen = []
      const proxy = new Proxy({}, { set(target, key, value) { seen.push(key); return true } })
      for (const o of [{}, {}, proxy]) o.x = 1
      seen
      """,
      "['x']"
    ),
    (
      """
      const p = {}; const seen = []
      for (let i = 0; i < 3; i++) {
        const o = Object.create(p); if (i === 2) Object.setPrototypeOf(p, { set x(v) { seen.push(v) } })
        o.x = i; seen.push(Object.hasOwn(o, 'x'))
      }
      seen
      """,
      "[true, true, 2, false]"
    ),
  ]

  @Test(arguments: changes)
  func cachedSitesSeeChanges(_ change: (source: String, expected: String)) {
    #expect(evaluate(change.source) == change.expected)
  }
}
