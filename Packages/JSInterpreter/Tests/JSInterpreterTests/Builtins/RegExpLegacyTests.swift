import Testing

/// Annex B's legacy RegExp features: %RegExp%'s static properties and
/// RegExp.prototype.compile.
@Suite struct RegExpLegacyTests {
  @Test(arguments: [
    ("/(b)(c)/.exec('abcd'); [RegExp.$1, RegExp.$2, RegExp.$3].join()", "b,c,"),
    ("/b/.test('abcd'); RegExp.leftContext + '|' + RegExp['$\\'']", "a|cd"),
    ("/(x)?b/.exec('ab'); RegExp.lastMatch + '|' + RegExp.lastParen + '|'", "b||"),
    ("/b/.exec('abc'); RegExp.input + RegExp.$_", "abcabc"),
    ("RegExp.input = 5; typeof RegExp.$_", "string"),
    ("Object.getOwnPropertyDescriptor(RegExp, '$1').set", "undefined"),
    ("Object.getOwnPropertyDescriptor(RegExp, 'input').enumerable", "false"),
    (
      "class R extends RegExp {}; new R('b').exec('abc');"
        + " try { RegExp.$1 } catch (e) { e instanceof TypeError }",
      "true"
    ),
    ("try { Object.create(RegExp).$1 } catch (e) { e instanceof TypeError }", "true"),
    ("var r = /a/g; r.compile('b', 'i'); r.source + r.flags + r.lastIndex", "bi0"),
    ("var r = /a/; r.compile(/c/m) === r && r.source + r.flags", "cm"),
    ("try { /a/.compile(/c/, 'g') } catch (e) { e instanceof TypeError }", "true"),
    (
      "class R extends RegExp {}; try { new R('a').compile('b') }"
        + " catch (e) { e instanceof TypeError }",
      "true"
    ),
  ])
  func legacyFeatures(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }
}
