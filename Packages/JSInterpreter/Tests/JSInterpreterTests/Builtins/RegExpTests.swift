import Testing

/// RegExp objects (ECMA-262 section 22.2) on JSRegExp's matcher.
@Suite struct RegExpTests {
  @Test(arguments: [
    ("/a(b)?c/.exec('xac').index + '|' + /a(b)?c/.exec('xac')[1]", "1|undefined"),
    ("var r = /o/g; r.exec('foo'); r.lastIndex", "2"),
    ("/(?<year>\\d{4})-(?<month>\\d\\d)/.exec('2026-12').groups.month", "12"),
    ("/b/d.exec('ab').indices[0].join()", "1,2"),
    ("new RegExp('a', 'gi').flags + new RegExp(/x/y).flags", "giy"),
    ("String(/a\\/b/) + new RegExp('/').source + new RegExp('').source", "/a\\/b/\\/(?:)"),
    ("'a1b2c3'.replace(/\\d/g, (d) => d * 2)", "a2b4c6"),
    ("'John Smith'.replace(/(\\w+)\\s(\\w+)/, '$2, $1')", "Smith, John"),
    ("'2026-12'.replace(/(?<y>\\d+)-(?<m>\\d+)/, '$<m>/$<y>')", "12/2026"),
    ("'a, b,c'.split(/\\s*,\\s*/).join('|')", "a|b|c"),
    ("'abc'.split(/(b)/).join('|')", "a|b|c"),
    ("'aaa'.match(/a/g).length + 'abc'.search(/c/)", "5"),
    ("[...'a1b2'.matchAll(/\\d/g)].map((m) => m.index).join()", "1,3"),
    ("/^\\p{Lu}/u.test('Ábc')", "true"),
    ("try { new RegExp('(') } catch (e) { e instanceof SyntaxError }", "true"),
    ("try { 'a'.matchAll(/a/) } catch (e) { e instanceof TypeError }", "true"),
    ("RegExp.escape('a.b*')", "\\x61\\.b\\*"),
    ("Object.prototype.toString.call(/x/)", "[object RegExp]"),
    ("RegExp.prototype.source + RegExp.prototype.global", "(?:)undefined"),
  ])
  func regExps(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }
}
