import Testing

/// The Object constructor and prototype (ECMA-262 section 20.1).
@Suite struct ObjectTests {
  @Test(arguments: [
    ("var o = Object.assign({ a: 1 }, { b: 2 }, null); o.a + o.b", "3"),
    ("Object.entries({ a: 1, b: 2 }).join('|')", "a,1|b,2"),
    ("Object.values({ a: 1, b: 2 }).join()", "1,2"),
    ("Object.fromEntries([['a', 1], ['b', 2]]).b", "2"),
    ("Object.getOwnPropertySymbols({ [Symbol.iterator]: 1, a: 2 }).length", "1"),
    ("Object.hasOwn({ a: 1 }, 'a') && !Object.hasOwn({}, 'toString')", "true"),
    ("Object.is(NaN, NaN) && !Object.is(0, -0)", "true"),
    ("var o = Object.seal({ a: 1 }); Object.isSealed(o) && !Object.isFrozen(o)", "true"),
    ("Object.isFrozen(Object.freeze({ a: 1 }))", "true"),
    ("Object.create({}, { x: { value: 4, enumerable: true } }).x", "4"),
    ("Object.defineProperties({}, { a: { value: 1 }, b: { get() { return 2 } } }).b", "2"),
    (
      "var g = Object.groupBy([1, 2, 3], (n) => n % 2 ? 'odd' : 'even'); g.odd + '|' + g.even",
      "1,3|2"
    ),
    ("Object.getPrototypeOf(Object.groupBy([], (x) => x))", "null"),
    ("Object.getOwnPropertyDescriptors({ a: 1 }).a.writable", "true"),
    ("({}).__proto__ === Object.prototype", "true"),
    (
      "var o = {}; o.__defineGetter__('x', () => 5); o.x + typeof o.__lookupGetter__('x')",
      "5function"
    ),
    ("class A {} Object.getPrototypeOf(Reflect.construct(Object, [], A)) === A.prototype", "true"),
  ])
  func objects(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }
}
