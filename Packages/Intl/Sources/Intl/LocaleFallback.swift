import Synchronization

/// The locales a lookup of CLDR data walks for a locale: the locale, then
/// each of its prefixes, then `und`, as `script/generate-locale-data` keeps
/// the lines for. A locale without a script whose likely script is not its
/// language's (`zh-TW`, written in Traditional Han where `zh` is in
/// Simplified) first walks the locale with that script (`zh-hant-tw`,
/// `zh-hant`), as CLDR's fallback through likely subtags does.
enum LocaleFallback {
  /// The chains worked out so far, since every lookup of locale data asks.
  private static let chains = Mutex<[String: [String]]>([:])

  /// A locale without extensions, in lowercase, then the locales it falls
  /// back to.
  static func chain(_ locale: String) -> [String] {
    if let chain = chains.withLock({ $0[locale] }) { return chain }
    let chain = uncachedChain(locale)
    chains.withLock { $0[locale] = chain }
    return chain
  }

  private static func uncachedChain(_ locale: String) -> [String] {
    let lowercased = locale.lowercased()
    guard let scripted = impliedScriptLocale(lowercased) else { return truncations(lowercased) }
    var chain = [lowercased]
    for each in truncations(scripted) + truncations(lowercased) where !chain.contains(each) {
      chain.append(each)
    }
    return chain
  }

  /// A locale, then each of its prefixes, then `und`.
  private static func truncations(_ locale: String) -> [String] {
    var subtags = locale.split(separator: "-")
    var chain: [String] = []
    while !subtags.isEmpty {
      chain.append(subtags.joined(separator: "-"))
      subtags.removeLast()
    }
    return chain.last == "und" ? chain : chain + ["und"]
  }

  /// The locale with its likely script, where it has no script and that
  /// script is not its language's likely script; else nil.
  private static func impliedScriptLocale(_ locale: String) -> String? {
    guard let identifier = LanguageIdentifier(subtags: locale), identifier.script == nil,
      identifier.region != nil
    else { return nil }
    let script = identifier.addingLikelySubtags.script
    let languageScript = LanguageIdentifier(language: identifier.language).addingLikelySubtags
      .script
    guard let script, script != languageScript else { return nil }
    var scripted = identifier
    scripted.script = script
    return scripted.lowercaseSubtags.joined(separator: "-")
  }
}
