import Testing

/// Intl.Locale (ECMA-402 section 14).
@Suite struct IntlLocaleTests {
  @Test(arguments: [
    ("Intl.Locale.length", "1"),
    ("Object.prototype.toString.call(new Intl.Locale('en'))", "[object Intl.Locale]"),
    ("new Intl.Locale('EN-latn-us').toString()", "en-Latn-US"),
    ("new Intl.Locale('mo').toString()", "ro"),
    ("new Intl.Locale('en-u-kn-true').toString()", "en-u-kn"),
    ("new Intl.Locale('und-Armn-SU', { language: 'ru' }).toString()", "ru-Armn-AM"),
    ("new Intl.Locale('en-US', { region: 'gb', script: 'latn' }).toString()", "en-Latn-GB"),
    ("new Intl.Locale('en', { variants: 'spanglis-oxendict' }).toString()", "en-oxendict-spanglis"),
    ("new Intl.Locale('en-u-ca-gregory', { calendar: 'buddhist' }).toString()", "en-u-ca-buddhist"),
    ("new Intl.Locale('en', { numeric: true, caseFirst: 'upper' }).toString()", "en-u-kf-upper-kn"),
    ("new Intl.Locale('en', { firstDayOfWeek: 1 }).toString()", "en-u-fw-mon"),
    ("new Intl.Locale(new Intl.Locale('en-US'), { region: 'GB' }).toString()", "en-GB"),
    ("try { Intl.Locale('en') } catch (e) { e instanceof TypeError }", "true"),
    ("try { new Intl.Locale(5) } catch (e) { e instanceof TypeError }", "true"),
    ("try { new Intl.Locale('en_US') } catch (e) { e instanceof RangeError }", "true"),
    (
      "try { new Intl.Locale('en', { region: 'GBR' }) } catch (e) { e instanceof RangeError }",
      "true"
    ),
    (
      "try { new Intl.Locale('en', { variants: 'fonipa-Fonipa' }) } catch (e) { e instanceof RangeError }",
      "true"
    ),
    (
      "try { new Intl.Locale('en', { hourCycle: 'h25' }) } catch (e) { e instanceof RangeError }",
      "true"
    ),
    (
      "try { new Intl.Locale('en', { calendar: 'ab' }) } catch (e) { e instanceof RangeError }",
      "true"
    ),
  ])
  func constructor(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }

  @Test(arguments: [
    ("baseName", "de-Latn-DE-1996-fonipa"),
    ("language", "de"),
    ("script", "Latn"),
    ("region", "DE"),
    ("variants", "1996-fonipa"),
    ("calendar", "gregory"),
    ("collation", "phonebk"),
    ("hourCycle", "h23"),
    ("caseFirst", ""),
    ("numeric", "false"),
    ("numberingSystem", "latn"),
    ("firstDayOfWeek", "undefined"),
  ])
  func accessor(_ name: String, _ expected: String) {
    let tag = "de-latn-de-fonipa-1996-u-ca-gregory-co-phonebk-hc-h23-kf-true-kn-false-nu-latn"
    #expect(evaluate("String(new Intl.Locale('\(tag)').\(name))") == expected)
  }

  @Test(arguments: [
    ("new Intl.Locale('en').maximize().toString()", "en-Latn-US"),
    ("new Intl.Locale('de-u-kf').maximize().toString()", "de-Latn-DE-u-kf"),
    ("new Intl.Locale('en-Latn-US').minimize().toString()", "en"),
    ("new Intl.Locale('zh-u-co-unihan').collation", "unihan"),
    ("new Intl.Locale('en-u-kn').numeric", "true"),
    ("String(new Intl.Locale('sv').script)", "undefined"),
    ("Intl.getCanonicalLocales(new Intl.Locale('ar'))[0]", "ar"),
    ("try { Intl.Locale.prototype.language } catch (e) { e instanceof TypeError }", "true"),
  ])
  func methods(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }
}
