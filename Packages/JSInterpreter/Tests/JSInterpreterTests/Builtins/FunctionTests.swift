import Testing

/// The Function constructor and Function.prototype (ECMA-262 section 20.2).
@Suite struct FunctionTests {
  @Test(arguments: [
    ("Function('a', 'b', 'return a + b')(2, 3)", "5"),
    ("new Function('return this')() === globalThis", "true"),
    ("Function('a,b', 'return b')(1, 2)", "2"),
    ("Function().name", "anonymous"),
    ("try { Function('}); (function(){', '') } catch (e) { e instanceof SyntaxError }", "true"),
    ("try { Function('', '}); (function(){') } catch (e) { e instanceof SyntaxError }", "true"),
    ("try { Function('/*', '*/){') } catch (e) { e instanceof SyntaxError }", "true"),
    ("Function.prototype[Symbol.hasInstance].call(Array, [])", "true"),
    ("try { Function.prototype.caller } catch (e) { e instanceof TypeError }", "true"),
    ("class F extends Function {} new F('return 1')() + (new F() instanceof F)", "2"),
  ])
  func functions(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }
}
