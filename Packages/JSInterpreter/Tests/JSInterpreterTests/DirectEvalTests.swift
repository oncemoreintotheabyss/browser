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

  /// A sloppy `var` that eval declares in a parameter's default lives in
  /// the environment every parameter expression closes over
  /// (FunctionDeclarationInstantiation step 20), a rest element's too.
  @Test(
    arguments: [
      (
        "var x = 'outside'; var p1, p2; (function (_ = p1 = function () { return x },"
          + " __ = (eval('var x = \"inside\"'), p2 = function () { return x })) {})();"
          + " p1() + ' ' + p2()",
        "inside inside"
      ),
      (
        "var x = 'outside'; var p1, p2; (function (_ = p1 = function () { return x },"
          + " ...[__ = (eval('var x = \"inside\"'), p2 = function () { return x })]) {})();"
          + " p1() + ' ' + p2()",
        "inside inside"
      ),
    ] as [(String, String)])
  func variablesDeclaredInParameters(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }

  /// Eval code is the string's code points (StringToCodePoints), so a lone
  /// surrogate in a literal stays one, not U+FFFD.
  @Test(
    arguments: [
      "var s = String.fromCharCode(0xD800); eval(\"'\" + s + \"'\").charCodeAt(0)",
      "var s = String.fromCharCode(0xD800); eval('/' + s + '/').source.charCodeAt(0)",
      "var s = String.fromCharCode(0xD800); (0, eval)(\"'\" + s + \"'\").charCodeAt(0)",
      "var s = String.fromCharCode(0xD800); (0, eval)('`' + s + '`').charCodeAt(0)",
    ])
  func loneSurrogates(_ source: String) {
    #expect(evaluate(source) == "55296")
  }
}
