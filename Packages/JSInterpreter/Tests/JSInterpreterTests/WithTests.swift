import Testing

/// The `with` statement and object environment records (ECMA-262 sections
/// 14.11 and 9.1.1.2).
@Suite struct WithTests {
  @Test(
    arguments: [
      ("var o = { x: 1 }; var x = 2; with (o) { x }", "1"),
      ("var o = {}; var x = 2; with (o) { x }", "2"),
      ("var o = { x: 1 }; with (o) { x = 5 } o.x", "5"),
      ("var o = {}; var x = 0; with (o) { x = 5 } x + ',' + ('x' in o)", "5,false"),
      ("var o = { x: 1 }; with (o) { x += 2; x++ } o.x", "4"),
      ("var o = { f() { return this } }; with (o) { f() === o }", "true"),
      ("function f() { return this } var o = {}; with (o) { f() === o }", "false"),
      ("var o = { x: 1 }; with (o) { var g = function () { return x } } o.x = 7; g()", "7"),
      ("function f(o) { var y = 1; with (o) { return y } } f({ y: 2 }) + f({})", "3"),
      ("var o = { x: 1, [Symbol.unscopables]: { x: true } }; var x = 2; with (o) { x }", "2"),
      ("var o = {}; with (o) { typeof missing }", "undefined"),
      ("var o = { x: 1 }; with (o) { delete x } 'x' in o", "false"),
      ("var o = { a: 1, b: 2 }; with (o) { [a, b] = [b, a] } o.a + ',' + o.b", "2,1"),
      ("1; with ({}) {}", "undefined"),
      ("with (null) {}", "Uncaught TypeError: Cannot convert null to object"),
      ("var o = { x: 1 }; with (o) { let x = 3; x }", "3"),
    ] as [(String, String)])
  func with(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }
}
