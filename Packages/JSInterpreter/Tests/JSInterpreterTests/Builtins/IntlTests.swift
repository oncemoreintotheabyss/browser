import Testing

/// The Intl object (ECMA-402 section 8).
@Suite struct IntlTests {
  @Test(arguments: [
    ("Object.prototype.toString.call(Intl)", "[object Intl]"),
    ("typeof Intl.getCanonicalLocales", "function"),
    ("Intl.getCanonicalLocales.length", "1"),
    ("Intl.getCanonicalLocales().length", "0"),
    ("Intl.getCanonicalLocales('EN-us')[0]", "en-US"),
    ("Intl.getCanonicalLocales(['ab-cd', 'ff', 'ab-Cd']).join()", "ab-CD,ff"),
    ("Intl.getCanonicalLocales('sgn-GR')[0]", "gss"),
    ("Intl.getCanonicalLocales({ length: 2, 1: 'de' }).join()", "de"),
    ("Intl.getCanonicalLocales({ toString() { return 'x' } }).length", "0"),
    ("try { Intl.getCanonicalLocales('en_US') } catch (e) { e instanceof RangeError }", "true"),
    ("try { Intl.getCanonicalLocales([1]) } catch (e) { e instanceof TypeError }", "true"),
    ("try { Intl.getCanonicalLocales(null) } catch (e) { e instanceof TypeError }", "true"),
  ])
  func intl(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }
}
