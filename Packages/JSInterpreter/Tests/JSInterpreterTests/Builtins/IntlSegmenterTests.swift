import Testing

/// Intl.Segmenter (ECMA-402 section 19) and Intl.DisplayNames (section 12).
@Suite struct IntlSegmenterTests {
  @Test(arguments: [
    (
      "[...new Intl.Segmenter('en', { granularity: 'word' }).segment('Hi, you')]"
        + ".map((s) => s.segment + ':' + s.isWordLike).join('|')",
      "Hi:true|,:false| :false|you:true"
    ),
    ("[...new Intl.Segmenter().segment('e\\u0301x')].length", "2"),
    ("new Intl.Segmenter('en').segment('abc').containing(1).segment", "b"),
    ("new Intl.Segmenter('en').segment('abc').containing(3)", "undefined"),
    (
      "new Intl.Segmenter('en', { granularity: 'sentence' }).resolvedOptions().granularity",
      "sentence"
    ),
    ("new Intl.DisplayNames('en', { type: 'region' }).of('us')", "United States"),
    ("new Intl.DisplayNames('en', { type: 'region', fallback: 'none' }).of('AA')", "undefined"),
    ("try { new Intl.DisplayNames('en') } catch (e) { e.name }", "TypeError"),
    (
      "try { new Intl.DisplayNames('en', { type: 'script' }).of('L') } catch (e) { e.name }",
      "RangeError"
    ),
  ])
  func segmenterAndDisplayNames(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }

  @Test func temporalObjectsAreFormatted() {
    let source = "new Temporal.PlainDate(2024, 9, 19).toLocaleString('en-US')"
    #expect(evaluate(source) == "9/19/2024")
  }
}
