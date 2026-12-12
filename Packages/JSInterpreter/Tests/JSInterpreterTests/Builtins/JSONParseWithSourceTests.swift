import Testing

/// JSON.rawJSON, JSON.isRawJSON, and the reviver's context (the
/// json-parse-with-source proposal).
@Suite struct JSONParseWithSourceTests {
  @Test(arguments: [
    (
      "JSON.stringify({ a: JSON.rawJSON('1e1000'), b: [JSON.rawJSON('\"x\"')] })",
      "{\"a\":1e1000,\"b\":[\"x\"]}"
    ),
    ("JSON.isRawJSON(JSON.rawJSON(1)) + ' ' + JSON.isRawJSON({ rawJSON: '1' })", "true false"),
    ("Object.isFrozen(JSON.rawJSON(1)) && Object.getPrototypeOf(JSON.rawJSON(1)) === null", "true"),
    ("try { JSON.rawJSON('{}') } catch (error) { error.constructor.name }", "SyntaxError"),
    ("try { JSON.rawJSON(' 1') } catch (error) { error.constructor.name }", "SyntaxError"),
  ])
  func rawJSON(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }

  @Test(arguments: [
    (
      "var s = []; JSON.parse('[1.0, \"a\", {\"b\": null}]', (k, v, c) => (s.push(c.source), v)); s.join()",
      "1.0,\"a\",null,,"
    ),
    (
      "JSON.parse('[1, 2]', function (k, v, c) { if (k === '0') this[1] = 3; return k === '1' ? c.source : v })[1]",
      "undefined"
    ),
  ])
  func reviverContext(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }
}
