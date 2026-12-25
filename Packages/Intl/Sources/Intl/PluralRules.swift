/// Which of CLDR's plural rules: for counting (`1 day`, `2 days`) or for
/// ordering (`1st`, `2nd`).
public enum PluralRuleType: String, Sendable, CaseIterable {
  case cardinal
  case ordinal
}

/// CLDR's plural rules, read once from the package's resources, and
/// ECMA-402's PluralRuleSelect over them.
public enum PluralRules {
  /// The categories in the order ECMA-402 lists them.
  static let categoryOrder = ["zero", "one", "two", "few", "many", "other"]

  /// The locales with rules of their own, in canonical form: the
  /// [[AvailableLocales]] of Intl.PluralRules.
  public static var locales: Set<String> { PluralRuleData.standard.locales }

  /// The categories a locale's rules of `type` have, in the order `zero`,
  /// `one`, `two`, `few`, `many`, `other`.
  public static func categories(locale: String, type: PluralRuleType) -> [String] {
    let rules = PluralRuleData.standard.rules(locale: locale, type: type)
    return categoryOrder.filter { category in
      category == "other" || rules.contains { $0.category == category }
    }
  }

  /// PluralRuleSelect ( locale, type, n, operands ): the category of the
  /// first rule of the locale whose condition holds, else `other`. A locale
  /// with no rules of its own takes those of its parent prefixes, and
  /// finally has only `other`.
  ///
  /// ECMA-402 section 17.5.3: <https://tc39.es/ecma402/#sec-pluralruleselect>
  public static func select(locale: String, type: PluralRuleType, operands: PluralOperands)
    -> String
  {
    let rules = PluralRuleData.standard.rules(locale: locale, type: type)
    return rules.first { $0.condition.isTrue(of: operands) }?.category ?? "other"
  }
}

/// One category's rule.
struct PluralRule: Sendable {
  var category: String
  var condition: PluralCondition
}

/// `plural-rules.txt`: each locale's rules of each type, keyed by the
/// locale's lowercase subtags.
struct PluralRuleData: Sendable {
  static let standard = PluralRuleData()

  let rules: [PluralRuleType: [String: [PluralRule]]]
  let locales: Set<String>

  private init() {
    var rules: [PluralRuleType: [String: [PluralRule]]] = [:]
    for record in LocaleDataResource.records(named: "plural-rules") where record.count >= 3 {
      guard let type = PluralRuleType(rawValue: record[0]) else { continue }
      rules[type, default: [:]][record[1], default: []] += []
      let condition = record.dropFirst(3).joined(separator: " ")
      guard record[2] != "other" else { continue }
      guard let parsed = PluralCondition(condition) else {
        preconditionFailure("plural-rules.txt has a condition Intl cannot read: \(condition)")
      }
      rules[type, default: [:]][record[1], default: []].append(
        PluralRule(category: record[2], condition: parsed))
    }
    self.rules = rules
    let keys = rules.values.flatMap(\.keys)
    locales = Set(keys.compactMap { LanguageTag(parsing: $0)?.description })
  }

  /// The rules of the longest prefix of `locale` in the data, leaving out
  /// `other`'s; none if no prefix is there.
  func rules(locale: String, type: PluralRuleType) -> [PluralRule] {
    let table = rules[type] ?? [:]
    var subtags = locale.lowercased().split(separator: "-").map(String.init)
    while !subtags.isEmpty {
      if let found = table[subtags.joined(separator: "-")] { return found }
      subtags.removeLast()
    }
    return []
  }
}
