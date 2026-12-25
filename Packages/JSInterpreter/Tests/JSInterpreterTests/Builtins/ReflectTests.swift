import Testing

/// The Reflect object (ECMA-262 section 28.1).
@Suite struct ReflectTests {
  @Test(arguments: [
    ("Reflect.apply(Math.max, null, [1, 3, 2])", "3"),
    ("class A { constructor(x) { this.x = x } } Reflect.construct(A, [7]).x", "7"),
    ("try { Reflect.construct(() => {}, []) } catch (e) { e instanceof TypeError }", "true"),
    ("Reflect.defineProperty(Object.freeze({}), 'a', { value: 1 })", "false"),
    ("Reflect.deleteProperty({ a: 1 }, 'a')", "true"),
    ("Reflect.get({ get x() { return this.y } }, 'x', { y: 9 })", "9"),
    ("Reflect.has({ a: 1 }, 'a') && !Reflect.has({}, 'b')", "true"),
    ("Reflect.ownKeys({ b: 1, 1: 2, [Symbol.iterator]: 3 }).length", "3"),
    ("var r = {}; Reflect.set({ set x(v) { this.v = v } }, 'x', 4, r); r.v", "4"),
    ("Reflect.setPrototypeOf(Object.preventExtensions({}), {})", "false"),
    ("Reflect.setPrototypeOf(Object.prototype, Object.create(null))", "false"),
    ("Reflect.setPrototypeOf(Object.prototype, null)", "true"),
    ("Object.prototype.toString.call(Reflect)", "[object Reflect]"),
    ("try { Reflect.get(1, 'a') } catch (e) { e instanceof TypeError }", "true"),
  ])
  func reflect(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }
}
