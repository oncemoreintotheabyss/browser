extension LanguageIdentifier {
  /// UTS 35 Annex C's alias replacement for a language identifier: the
  /// languageAlias rules, then scriptAlias, territoryAlias, and variantAlias,
  /// again until nothing changes.
  func replacingAliases(_ data: AliasData = .standard) -> Self {
    var identifier = self
    // CLDR's rules settle in a few rounds; the bound only stops a cycle.
    for _ in 0..<8 {
      let replaced = identifier.replacingOneRoundOfAliases(data)
      if replaced == identifier { break }
      identifier = replaced
    }
    return identifier
  }

  private func replacingOneRoundOfAliases(_ data: AliasData) -> Self {
    var identifier = self
    if let (type, replacement) = identifier.bestLanguageRule(data) {
      identifier = identifier.applying(type: type, replacement: replacement)
    }
    if let script = identifier.script, let replacement = data.scripts[script] {
      identifier.script = replacement
    }
    if let region = identifier.region, let replacements = data.regions[region] {
      identifier.region = identifier.likelyRegion(among: replacements, data)
    }
    identifier.variants = identifier.variants.map { data.variants[$0] ?? $0 }
    return identifier
  }

  /// The languageAlias rule that matches with the most fields (the first of
  /// them in `ruleTypes()` on a tie): the rule's type parsed, and its
  /// replacement.
  private func bestLanguageRule(_ data: AliasData) -> (LanguageIdentifier, LanguageIdentifier)? {
    var best: (type: LanguageIdentifier, replacement: LanguageIdentifier)?
    for type in ruleTypes() {
      guard let replacement = data.languages[type.lowercaseSubtags.joined(separator: "-")] else {
        continue
      }
      if best.map({ type.fieldCount > $0.type.fieldCount }) ?? true {
        best = (type: type, replacement: replacement)
      }
    }
    return best.map { ($0.type, $0.replacement) }
  }

  private static func withAndWithout(_ subtag: String?) -> [String?] {
    subtag == nil ? [nil] : [subtag, nil]
  }

  /// The rule types that would match: the language or `und`, with or without
  /// the script and the region, and with no variants, one, or two.
  private func ruleTypes() -> [LanguageIdentifier] {
    let languages = language == "und" ? ["und"] : [language, "und"]
    let sortedVariants = variants.sorted()
    var variantChoices: [[String]] = [[]] + sortedVariants.map { [$0] }
    for (offset, first) in sortedVariants.enumerated() {
      variantChoices += sortedVariants.dropFirst(offset + 1).map { [first, $0] }
    }
    var types: [LanguageIdentifier] = []
    for language in languages {
      for script in Self.withAndWithout(script) {
        for region in Self.withAndWithout(region) {
          types += variantChoices.map {
            LanguageIdentifier(language: language, script: script, region: region, variants: $0)
          }
        }
      }
    }
    return types
  }

  /// How many fields a rule's type matches: a language other than `und`,
  /// a script, a region, and each variant.
  private var fieldCount: Int {
    (language == "und" ? 0 : 1) + (script == nil ? 0 : 1) + (region == nil ? 0 : 1)
      + variants.count
  }

  /// Annex C's replacement: a field the type matched takes the replacement's
  /// value, even none; another field keeps its value, or takes the
  /// replacement's if it had none.
  private func applying(type: Self, replacement: Self) -> Self {
    let language =
      type.language != "und" || self.language == "und" ? replacement.language : self.language
    var variants = self.variants.filter { !type.variants.contains($0) }
    for variant in replacement.variants where !variants.contains(variant) {
      variants.append(variant)
    }
    return Self(
      language: language,
      script: type.script != nil ? replacement.script : (script ?? replacement.script),
      region: type.region != nil ? replacement.region : (region ?? replacement.region),
      variants: variants.sorted())
  }

  /// One of a split region's replacements: the likely region of the language
  /// and script if it is one of them, or else the first.
  private func likelyRegion(among replacements: [String], _ data: AliasData) -> String? {
    guard replacements.count > 1 else { return replacements.first }
    var keys = [language]
    if let script {
      keys = [language + "-" + script, language, "und-" + script]
    }
    let likely = keys.lazy.compactMap { data.likelySubtags[$0]?.region }.first
    if let likely, replacements.contains(likely) {
      return likely
    }
    return replacements.first
  }
}
