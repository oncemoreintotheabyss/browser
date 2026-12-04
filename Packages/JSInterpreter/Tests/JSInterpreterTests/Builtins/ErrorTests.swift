import Testing

/// Error objects with [[ErrorData]], and AggregateError (ECMA-262 section
/// 20.5).
@Suite struct ErrorTests {
  @Test(arguments: [
    ("Error.isError(new TypeError('x'))", "true"),
    ("Error.isError({ __proto__: Error.prototype })", "false"),
    ("Object.prototype.toString.call(new RangeError())", "[object Error]"),
    ("var e; try { null.x } catch (caught) { e = caught } Error.isError(e)", "true"),
    ("new Error('m', { cause: 7 }).cause", "7"),
    ("var a = new AggregateError([1, 2], 'm'); a.errors.length + a.message", "2m"),
    ("Object.getPrototypeOf(AggregateError) === Error", "true"),
    ("new AggregateError([]) instanceof Error", "true"),
  ])
  func errors(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }
}
