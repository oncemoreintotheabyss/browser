import Testing

/// The Intl Locale Info proposal's methods of Intl.Locale.prototype.
@Suite struct IntlLocaleInfoTests {
  @Test(arguments: [
    ("new Intl.Locale('fa-IR').getCalendars()[0]", "persian"),
    ("new Intl.Locale('th-u-ca-gregory').getCalendars().join()", "gregory"),
    ("new Intl.Locale('de').getCollations().join()", "emoji,eor"),
    ("new Intl.Locale('en-US').getHourCycles().join()", "h12,h23"),
    ("new Intl.Locale('ar').getNumberingSystems().join()", "latn,arab"),
    ("new Intl.Locale('en').getTimeZones()", "undefined"),
    ("new Intl.Locale('en-US').getTimeZones().includes('America/New_York')", "true"),
    ("new Intl.Locale('ar').getTextInfo().direction", "rtl"),
    ("Object.keys(new Intl.Locale('en-Zyyy').getTextInfo()).length", "0"),
    ("JSON.stringify(new Intl.Locale('en-US').getWeekInfo())", #"{"firstDay":7,"weekend":[6,7]}"#),
    ("new Intl.Locale('en', { firstDayOfWeek: 'wed' }).getWeekInfo().firstDay", "3"),
    (
      "try { Intl.Locale.prototype.getWeekInfo.call({}) } catch (e) { e instanceof TypeError }",
      "true"
    ),
  ])
  func infoMethods(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }
}
