import JSInterpreter
import Testing

/// Proper tail calls in strict code (ECMA-262 section 15.10, PrepareForTailCall).
@Suite struct TailCallTests {
  @Test(arguments: [
    "function f(n) { return n === 0 ? 'done' : f(n - 1); } f(100000)",
    "function f(n) { if (n === 0) return 'done'; return f(n - 1); } f(100000)",
    "function f(n) { return n === 0 ? 'done' : (0, f(n - 1)); } f(100000)",
    "function f(n) { return n === 0 && 'done' || f(n - 1); } f(100000)",
    "function f(s, n) { if (n === 0) return 'done'; return f`${n - 1}`; } f(null, 100000)",
    "var f = (n) => n === 0 ? 'done' : f(n - 1); f(100000)",
    "function f(n) { switch (0) { default: if (n === 0) return 'done'; return f(n - 1); } } f(100000)",
    "function f(n) { try { throw 0; } catch (e) { return n === 0 ? 'done' : f(n - 1); } } f(100000)",
  ])
  func strictCallsInTailPositionReuseTheFrame(_ source: String) {
    var runtime = JSRuntime()
    runtime.stepLimit = 5_000_000
    #expect(evaluate("'use strict'; " + source, in: &runtime) == "done")
  }

  @Test(arguments: [
    "function f(n) { return n === 0 ? 'done' : f(n - 1); } f(100000)",
    "'use strict'; function f(n) { try { return n === 0 ? 'done' : f(n - 1); } finally {} } f(100000)",
    "'use strict'; function f(n) { try { return n === 0 ? 'done' : f(n - 1); } catch (e) { throw e; } } f(100000)",
  ])
  func otherCallsStillUseAFrame(_ source: String) {
    #expect(evaluate(source).hasPrefix("Uncaught RangeError"))
  }

  @Test func aTailCallFromAConstructorStillReturnsThis() {
    let source = """
      'use strict'; function g() { return 1; } function C() { return g(); } typeof new C()
      """
    #expect(evaluate(source) == "object")
  }

  @Test func aTailCallToAClassConstructorThrows() {
    let source = "'use strict'; class C {} function f() { return C(); } f()"
    #expect(evaluate(source).hasPrefix("Uncaught TypeError"))
  }

  @Test func aTailCallGivesTheCalleeItsArgumentsAndThis() {
    let source = """
      'use strict';
      var o = { m(a, b, c) { return [this === o, a, b, c, arguments.length].join(); } };
      function f(x) { var unused = [1, 2, 3]; return o.m(x, x + 1); }
      f(5)
      """
    #expect(evaluate(source) == "true,5,6,,2")
  }
}
