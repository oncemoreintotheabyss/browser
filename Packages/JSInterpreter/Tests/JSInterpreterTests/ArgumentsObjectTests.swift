import JSHeap
import Testing

/// Arguments objects (ECMA-262 section 10.4.4): mapped in sloppy mode
/// functions with simple parameters, unmapped otherwise.
@Suite struct ArgumentsObjectTests {
  @Test(
    arguments: [
      ("function f(a) { arguments[0] = 2; return a } f(1)", "2"),
      ("function f(a) { a = 2; return arguments[0] } f(1)", "2"),
      ("function f(a, a) { arguments[1] = 3; return a } f(1, 2)", "3"),
      ("function f(a, a) { arguments[0] = 3; return a } f(1, 2)", "2"),
      ("function f(a) { arguments[0] = 2; return a } f()", "undefined"),
      ("function f(a) { delete arguments[0]; arguments[0] = 2; return a } f(1)", "1"),
      (
        "function f(a) { Object.defineProperty(arguments, '0', { writable: false }); a = 2;"
          + " return arguments[0] } f(1)", "1"
      ),
      ("function f(a) { return () => { a = 5; return arguments[0] } } f(1)()", "5"),
      ("function f(a) { 'use strict'; arguments[0] = 2; return a } f(1)", "1"),
      ("function f(a = 0) { arguments[0] = 2; return a } f(1)", "1"),
      (
        "function f(a = 0) { return typeof Object.getOwnPropertyDescriptor(arguments, 'callee')"
          + ".get } f()", "function"
      ),
      ("function f(a) { return arguments.callee === f } f()", "true"),
      (
        "function f() { return Object.prototype.toString.call(arguments) } f()",
        "[object Arguments]"
      ),
      (
        "function f() { 'use strict'; return Object.prototype.toString.call(arguments) } f()",
        "[object Arguments]"
      ),
      (
        "function f() { delete arguments.callee; return Object.prototype.toString.call(arguments) }"
          + " f()", "[object Arguments]"
      ),
      ("Object.prototype.toString.call({ callee: 1 })", "[object Object]"),
    ] as [(String, String)])
  func arguments(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }

  @Test func theEnvironmentOutlivesTheCall() {
    let source = "function f(a) { return arguments } var o = f(1); o[0] = 4; o[0]"
    #expect(evaluate(source, policy: .stress) == "4")
  }
}
