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

  /// A script's function gives its [[SourceText]].
  @Test(arguments: [
    ("String(function f(a, b) { return a; })", "function f(a, b) { return a; }"),
    ("String(async (x) => x)", "async (x) => x"),
    ("String({ get 'c d'() { return 1; } }.__lookupGetter__('c d'))", "get 'c d'() { return 1; }"),
    ("var k = 'm'; String({ [k]() {} }[k])", "[k]() {}"),
    ("String(class A { static m() {} }.m)", "m() {}"),
    ("String(class A { constructor() {} })", "class A { constructor() {} }"),
    ("String((class {}))", "class {}"),
    ("var s = 'é 😀'; String(function g() {})", "function g() {}"),
    ("String(function 𝒻() {})", "function 𝒻() {}"),
    ("String(Function('a', 'b', 'return a'))", "function anonymous(a,b\n) {\nreturn a\n}"),
    ("String(Function())", "function anonymous(\n) {\n\n}"),
  ])
  func sourceText(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }

  /// A function made from strings parses their code points
  /// (StringToCodePoints), so a lone surrogate stays one, in its literals
  /// and in its [[SourceText]].
  @Test(arguments: [
    "Function(\"return '\" + String.fromCharCode(0xD800) + \"'\")().charCodeAt(0)",
    "Function('a = \"' + String.fromCharCode(0xD800) + '\"', 'return a')().charCodeAt(0)",
    "String(Function(\"'\" + String.fromCharCode(0xD800) + \"'\")).charCodeAt(25)",
  ])
  func loneSurrogates(_ source: String) {
    #expect(evaluate(source) == "55296")
  }
}
