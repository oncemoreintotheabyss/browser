import Testing

/// Annex B's String.prototype.substr and HTML methods (ECMA-262 section B.2.2).
@Suite struct StringAnnexBTests {
  @Test(arguments: [
    ("'abcdef'.substr(2, 3)", "cde"),
    ("'abcdef'.substr(-2)", "ef"),
    ("'abcdef'.substr(-10, 2)", "ab"),
    ("'abcdef'.substr(4, -1)", ""),
    ("'abcdef'.substr(NaN, Infinity)", "abcdef"),
  ])
  func substr(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }

  @Test(arguments: [
    ("'x'.anchor('a\"b')", "<a name=\"a&quot;b\">x</a>"),
    ("'x'.bold()", "<b>x</b>"),
    ("'x'.fontsize(7)", "<font size=\"7\">x</font>"),
    ("'x'.link('u')", "<a href=\"u\">x</a>"),
    ("try { String.prototype.big.call(null) } catch (error) { error.name }", "TypeError"),
  ])
  func htmlMethods(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }
}
