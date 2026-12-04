import Testing

/// The Number constructor and prototype (ECMA-262 section 21.1).
@Suite struct NumberTests {
  @Test(arguments: [
    ("Number.MAX_SAFE_INTEGER", "9007199254740991"),
    ("Number.isInteger(5.0) && !Number.isInteger(5.5)", "true"),
    ("Number.isSafeInteger(2 ** 53)", "false"),
    ("(255).toString(16)", "ff"),
    ("(1.005).toFixed(2)", "1.00"),
    ("(123.456).toExponential(2)", "1.23e+2"),
    ("(0.000123).toPrecision(2)", "0.00012"),
    ("try { (1).toFixed(101) } catch (e) { e instanceof RangeError }", "true"),
    ("parseInt('  0x1F') + parseFloat('1.5px')", "32.5"),
    ("Number.parseInt === parseInt", "true"),
  ])
  func numbers(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }
}
