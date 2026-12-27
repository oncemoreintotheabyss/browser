import Testing

/// The Function constructor and Function.prototype (ECMA-262 section 20.2).
@Suite struct FunctionTests {
  @Test(arguments: [
    ("Function('a', 'b', 'return a + b')(2, 3)", "5"),
    ("new Function('return this')() === globalThis", "true"),
    ("Function('a,b', 'return b')(1, 2)", "2"),
    ("Function().name", "anonymous"),
    ("Function('return typeof anonymous')()", "undefined"),
    ("Function('return function () { eval(\"\"); return typeof anonymous }')()()", "undefined"),
    (
      "var d = Object.getOwnPropertyDescriptor(Function(), 'name');"
        + " [d.writable, d.enumerable, d.configurable].join()",
      "false,false,true"
    ),
    ("try { Function('}); (function(){', '') } catch (e) { e instanceof SyntaxError }", "true"),
    ("try { Function('', '}); (function(){') } catch (e) { e instanceof SyntaxError }", "true"),
    ("try { Function('/*', '*/){') } catch (e) { e instanceof SyntaxError }", "true"),
    ("Function.prototype[Symbol.hasInstance].call(Array, [])", "true"),
    ("try { Function.prototype.caller } catch (e) { e instanceof TypeError }", "true"),
    ("function f() { return f.caller } (function () { 'use strict'; return f() })()", "null"),
    (
      "var d = Object.getOwnPropertyDescriptor(function () {}, 'caller');"
        + " [d.value, d.writable, d.enumerable, d.configurable].join()",
      ",false,false,false"
    ),
    ("Function('return 1').hasOwnProperty('caller')", "true"),
    ("(function () { 'use strict' }).hasOwnProperty('caller')", "false"),
    (
      "[() => 1, function* () {}, async function () {}, { m() {} }.m, class {}]"
        + ".some(f => f.hasOwnProperty('caller'))", "false"
    ),
    ("class F extends Function {} new F('return 1')() + (new F() instanceof F)", "2"),
  ])
  func functions(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }

  /// A built-in's NativeFunction text names it with its [[InitialName]].
  @Test(arguments: [
    ("String(Array)", "function Array() { [native code] }"),
    ("Array.name = 'x'; String(Array)", "function Array() { [native code] }"),
    ("String(Math.max)", "function max() { [native code] }"),
    ("String(RegExp.prototype[Symbol.split])", "function [Symbol.split]() { [native code] }"),
    (
      "String(Object.getOwnPropertyDescriptor(RegExp.prototype, 'flags').get)",
      "function get flags() { [native code] }"
    ),
    ("String(Math.max.bind())", "function () { [native code] }"),
    (
      "String(Object.getOwnPropertyDescriptor(RegExp, '$&').get)",
      "function () { [native code] }"
    ),
    ("String(Function.prototype)", "function () { [native code] }"),
  ])
  func builtinToString(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }
}
