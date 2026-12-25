/// The locales a lookup of CLDR data walks for a locale: the locale, then
/// each of its prefixes, then `und`, as `script/generate-locale-data` keeps
/// the lines for.
enum LocaleFallback {
  /// A lowercase locale without extensions, then each of its prefixes, then
  /// `und`.
  static func chain(_ locale: String) -> [String] {
    var subtags = locale.lowercased().split(separator: "-")
    var chain: [String] = []
    while !subtags.isEmpty {
      chain.append(subtags.joined(separator: "-"))
      subtags.removeLast()
    }
    return chain.last == "und" ? chain : chain + ["und"]
  }
}
