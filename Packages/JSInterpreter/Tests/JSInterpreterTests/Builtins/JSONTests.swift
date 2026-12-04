import Testing

/// The JSON object (ECMA-262 section 25.5).
@Suite struct JSONTests {
  @Test(arguments: [
    ("JSON.parse('{\"a\": [1, 2.5e1, true, null, \"x\\\\n\"]}').a[1]", "25"),
    ("JSON.parse('\"\\\\u0041\"')", "A"),
    ("try { JSON.parse('{a: 1}') } catch (e) { e instanceof SyntaxError }", "true"),
    ("try { JSON.parse('01') } catch (e) { e instanceof SyntaxError }", "true"),
    ("JSON.parse('[1, 2, 3]', (k, v) => typeof v === 'number' ? v * 2 : v).join()", "2,4,6"),
    ("JSON.parse('{\"a\": 1, \"b\": 2}', (k, v) => k === 'a' ? undefined : v).a", "undefined"),
    ("JSON.stringify({ a: [1, 'b', null, undefined], c: () => 1 })", "{\"a\":[1,\"b\",null,null]}"),
    ("JSON.stringify({ a: 1, b: 2 }, ['b'])", "{\"b\":2}"),
    ("JSON.stringify({ a: 1 }, (k, v) => typeof v === 'number' ? v + 1 : v)", "{\"a\":2}"),
    ("JSON.stringify([1], null, 2)", "[\n  1\n]"),
    ("JSON.stringify({ toJSON() { return 'x' } })", "\"x\""),
    ("JSON.stringify('\\uD800\\u0001')", "\"\\ud800\\u0001\""),
    (
      "JSON.stringify(new Number(3)) + JSON.stringify(NaN) + JSON.stringify(undefined)",
      "3nullundefined"
    ),
    ("var o = {}; o.o = o; try { JSON.stringify(o) } catch (e) { e instanceof TypeError }", "true"),
  ])
  func json(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }
}
