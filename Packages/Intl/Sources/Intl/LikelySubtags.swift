extension LanguageIdentifier {
  /// UTS 35's Add Likely Subtags: the language, script, and region filled in
  /// from CLDR's likely subtags, keeping the variants. Returns the
  /// identifier unchanged if nothing matches, as ECMA-402's `maximize` does.
  public var addingLikelySubtags: Self {
    addingLikelySubtags(.standard) ?? self
  }

  /// UTS 35's Remove Likely Subtags, favoring the region: the shortest of
  /// the language alone, with its region, or with its script, that adds the
  /// same likely subtags back, keeping the variants.
  public var removingLikelySubtags: Self {
    removingLikelySubtags(.standard)
  }

  func addingLikelySubtags(_ data: AliasData) -> Self? {
    let script = script
    let region = region
    var keys: [String] = []
    if let script, let region {
      keys.append([language, script, region].joined(separator: "-"))
    }
    if let region {
      keys.append(language + "-" + region)
    }
    if let script {
      keys.append(language + "-" + script)
    }
    keys.append(language)
    if let script, language != "und" {
      keys.append("und-" + script)
    }
    guard let match = keys.lazy.compactMap({ data.likelySubtags[$0] }).first else { return nil }
    return Self(
      language: language == "und" ? match.language : language,
      script: script ?? match.script,
      region: region ?? match.region,
      variants: variants)
  }

  func removingLikelySubtags(_ data: AliasData) -> Self {
    guard let maximal = addingLikelySubtags(data) else { return self }
    let trials = [
      Self(language: maximal.language),
      Self(language: maximal.language, region: maximal.region),
      Self(language: maximal.language, script: maximal.script),
    ]
    for trial in trials {
      if let added = trial.addingLikelySubtags(data),
        added.withoutVariants == maximal.withoutVariants
      {
        var minimal = trial
        minimal.variants = variants
        return minimal
      }
    }
    return maximal
  }

  private var withoutVariants: Self {
    Self(language: language, script: script, region: region)
  }
}
