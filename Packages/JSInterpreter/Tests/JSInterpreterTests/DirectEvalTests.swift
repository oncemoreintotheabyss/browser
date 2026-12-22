import Testing

/// Calls written `eval(...)` (ECMA-262 section 13.3.6.1), which are direct
/// evals when the callee is %eval%, spread arguments included.
@Suite struct DirectEvalTests {
  @Test(
    arguments: [
      ("function f() { var x = 1; return eval(...['x']) } f()", "1"),
      ("var x = 'global'; function f() { var x = 'local'; return eval(...['x', 2]) } f()", "local"),
      ("function f() { return eval(...[]) } f()", "undefined"),
      ("function f() { return eval(...[1]) } f()", "1"),
      ("function f(s) { var eval = (s) => s + '!'; return eval(...[s]) } f('x')", "x!"),
      ("function f() { 'use strict'; eval(...['var y = 1']); return typeof y } f()", "undefined"),
    ] as [(String, String)])
  func spreadArguments(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }
}
