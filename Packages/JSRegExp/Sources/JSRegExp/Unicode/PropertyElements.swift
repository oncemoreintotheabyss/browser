import Synchronization

/// The CharSet of each `\p{...}` property: "the CharSet containing all Unicode code points whose
/// character database definition includes the property" (22.2.2.9, CompileToCharSet of
/// UnicodePropertyValueExpression). Each set is built once per process and kept, since a scan of
/// every code point is not free.
enum PropertyElements {
  private static let cache = Mutex<[JSRegExpProperty: CharSet]>([:])

  /// The characters (and, for a property of strings, strings) with `property`.
  static func elements(of property: JSRegExpProperty) -> CharSet {
    if let cached = cache.withLock({ $0[property] }) { return cached }
    let elements = build(property)
    cache.withLock { $0[property] = elements }
    return elements
  }

  private static func build(_ property: JSRegExpProperty) -> CharSet {
    switch property {
    case .generalCategory(let name): CharSet(characters: ICUProperties.generalCategory(name))
    case .script(let name): CharSet(characters: ICUProperties.script(name))
    case .scriptExtensions(let name):
      CharSet(characters: ScriptExtensions.shared.characters(ofScript: name))
    case .binary(let name): CharSet(characters: ICUProperties.binary(name))
    case .ofStrings(let name): EmojiSequences.shared.elements(of: name)
    }
  }
}
