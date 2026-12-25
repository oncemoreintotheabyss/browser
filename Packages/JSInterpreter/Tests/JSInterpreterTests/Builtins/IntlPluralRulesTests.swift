import Testing

/// Intl.PluralRules (ECMA-402 section 17).
@Suite struct IntlPluralRulesTests {
  @Test(arguments: [
    ("Intl.PluralRules.length", "0"),
    ("Object.prototype.toString.call(new Intl.PluralRules())", "[object Intl.PluralRules]"),
    ("new Intl.PluralRules('en').select(1)", "one"),
    ("new Intl.PluralRules('en').select(2)", "other"),
    ("new Intl.PluralRules('en').select(1.5)", "other"),
    ("new Intl.PluralRules('en', { minimumFractionDigits: 1 }).select(1)", "other"),
    ("new Intl.PluralRules('en', { type: 'ordinal' }).select(22)", "two"),
    ("new Intl.PluralRules('en').select(Infinity)", "other"),
    ("new Intl.PluralRules('fr', { notation: 'compact' }).select(1.5e6)", "many"),
    ("new Intl.PluralRules('fr').select(1.5e6)", "other"),
    ("new Intl.PluralRules('en-US').selectRange(102, 201)", "other"),
    (
      "new Intl.PluralRules('ar').resolvedOptions().pluralCategories.join()",
      "zero,one,two,few,many,other"
    ),
    (
      "Object.keys(new Intl.PluralRules('en').resolvedOptions()).join()",
      "locale,type,notation,minimumIntegerDigits,minimumFractionDigits,maximumFractionDigits,"
        + "pluralCategories,roundingIncrement,roundingMode,roundingPriority,trailingZeroDisplay"
    ),
    ("Intl.PluralRules.supportedLocalesOf(['en-US', 'zz']).join()", "en-US"),
    (
      "try { new Intl.PluralRules('en', { type: 'x' }) } catch (e) { e instanceof RangeError }",
      "true"
    ),
    (
      "try { Intl.PluralRules() } catch (e) { e instanceof TypeError }",
      "true"
    ),
    (
      "try { new Intl.PluralRules('en').selectRange(1) } catch (e) { e instanceof TypeError }",
      "true"
    ),
  ])
  func pluralRules(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }
}
