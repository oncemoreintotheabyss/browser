import Testing

/// The Math object (ECMA-262 section 21.3).
@Suite struct MathTests {
  @Test(arguments: [
    ("Math.round(0.49999999999999994) + Math.round(-0.5) + Math.round(2.5)", "3"),
    ("1 / Math.round(-0.2)", "-Infinity"),
    ("Math.clz32(1) + Math.imul(0xffffffff, 5)", "26"),
    ("Math.hypot(3, 4) + Math.hypot(NaN, Infinity)", "Infinity"),
    ("Math.sign(-3) + Math.cbrt(27) + Math.log2(8)", "5"),
    ("Math.fround(5.5) + Math.trunc(-4.7)", "1.5"),
    ("var r = Math.random(); r >= 0 && r < 1", "true"),
    ("Math.SQRT2 === Math.sqrt(2)", "true"),
  ])
  func math(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }
}
