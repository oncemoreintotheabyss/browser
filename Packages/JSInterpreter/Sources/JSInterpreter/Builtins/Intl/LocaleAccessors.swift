import Intl
import JSHeap

/// The accessors of Intl.Locale.prototype (ECMA-402 section 14.3), each
/// read from the [[Locale]] tag.
extension JSRuntime {
  /// The accessors for the language identifier's parts, by name.
  static let localeIdentifierAccessors: [(String, @Sendable (LanguageIdentifier) -> String?)] = [
    ("baseName", { $0.description }),
    ("language", { $0.language }),
    ("region", { $0.region?.uppercased() }),
    (
      "script",
      { identifier in identifier.script.map { $0.prefix(1).uppercased() + $0.dropFirst() } }
    ),
    ("variants", { $0.variants.isEmpty ? nil : $0.variants.joined(separator: "-") }),
  ]

  /// The accessors for Unicode extension keywords, by name and key.
  static let localeKeywordAccessors: [(String, String)] = [
    ("calendar", "ca"),
    ("caseFirst", "kf"),
    ("collation", "co"),
    ("firstDayOfWeek", "fw"),
    ("hourCycle", "hc"),
    ("numberingSystem", "nu"),
  ]

  mutating func installLocaleAccessors(_ prototype: JSObject, _ context: RealmContext) {
    for (name, part) in Self.localeIdentifierAccessors {
      defineGetter(prototype, key: heap.propertyKey(name), name: name, context) {
        runtime, call throws(JSThrow) in
        let tag = try runtime.thisLocale(call, name)
        return runtime.optionalString(part(tag.identifier))
      }
    }
    for (name, key) in Self.localeKeywordAccessors {
      defineGetter(prototype, key: heap.propertyKey(name), name: name, context) {
        runtime, call throws(JSThrow) in
        let tag = try runtime.thisLocale(call, name)
        return runtime.optionalString(Self.keywordValue(of: tag, key: key))
      }
    }
    defineGetter(prototype, key: heap.propertyKey("numeric"), name: "numeric", context) {
      runtime, call throws(JSThrow) in
      let tag = try runtime.thisLocale(call, "numeric")
      return .boolean(["", "true"].contains(Self.keywordValue(of: tag, key: "kn")))
    }
  }

  /// The value of the tag's keyword for `key`, its subtags joined with
  /// hyphens (the empty string for none), or nil without the keyword.
  static func keywordValue(of tag: LanguageTag, key: String) -> String? {
    let keyword = tag.unicodeExtension?.keywords.first { $0.key == key }
    return keyword.map { $0.value.joined(separator: "-") }
  }

  /// A string, or undefined for nil.
  mutating func optionalString(_ string: String?) -> JSValue {
    guard let string else { return .undefined }
    return .string(heap.makeString(string))
  }
}
