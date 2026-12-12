import Testing

/// Math.sumPrecise (the Math.sumPrecise proposal, ECMA-262 section 21.3.2.34).
@Suite struct MathSumPreciseTests {
  @Test(arguments: [
    ("Math.sumPrecise([1, 2, 3])", "6"),
    ("Math.sumPrecise([0.1, 0.1])", "0.2"),
    ("Math.sumPrecise([1e30, 0.1, -1e30])", "0.1"),
    ("Math.sumPrecise([8.98846567431158e+307, 8.98846567431158e+307])", "Infinity"),
    ("Math.sumPrecise([5e-324, -5e-324, 5e-324])", "5e-324"),
    ("Object.is(Math.sumPrecise([]), -0)", "true"),
    ("Object.is(Math.sumPrecise([-0, 0]), 0)", "true"),
    ("Math.sumPrecise([Infinity, -Infinity])", "NaN"),
    ("Math.sumPrecise([-Infinity, 1e308])", "-Infinity"),
  ])
  func sums(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }

  @Test func throwsOnANonNumberWithoutConverting() {
    let source = "try { Math.sumPrecise([1n]) } catch (error) { error.constructor.name }"
    #expect(evaluate(source) == "TypeError")
  }
}
