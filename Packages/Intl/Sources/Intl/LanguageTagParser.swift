/// Reads a `unicode_locale_id` a subtag at a time, for
/// `LanguageTag(parsing:)`.
struct LanguageTagParser {
  private let subtags: [String]
  private var index = 0

  private init(subtags: [String]) {
    self.subtags = subtags
  }

  /// The tag, or nil if `string` is not structurally valid.
  static func parse(_ string: String) -> LanguageTag? {
    let isAllowed = string.utf8.allSatisfy { byte in
      byte == UInt8(ascii: "-") || Subtag.isDigit(byte) || Subtag.isLetter(byte | 0x20)
    }
    guard isAllowed else { return nil }
    let subtags = string.lowercased().split(separator: "-", omittingEmptySubsequences: false).map(
      String.init)
    guard !subtags.contains(where: \.isEmpty) else { return nil }
    var parser = Self(subtags: subtags)
    return parser.tag()
  }

  private var current: String? { index < subtags.count ? subtags[index] : nil }

  /// Takes the current subtag if it is one `kind` accepts.
  private mutating func take(_ kind: (String) -> Bool) -> String? {
    guard let current, kind(current) else { return nil }
    index += 1
    return current
  }

  private mutating func takeAll(_ kind: (String) -> Bool) -> [String] {
    var taken: [String] = []
    while let subtag = take(kind) {
      taken.append(subtag)
    }
    return taken
  }

  private mutating func tag() -> LanguageTag? {
    guard let identifier = languageIdentifier() else { return nil }
    var tag = LanguageTag(identifier: identifier)
    var singletons: Set<String> = []
    while let singleton = take(Subtag.isSingleton) {
      guard singletons.insert(singleton).inserted, extensionBody(singleton, into: &tag) else {
        return nil
      }
    }
    if take({ $0 == "x" }) != nil {
      tag.privateUse = takeAll(Subtag.isPrivateUse)
      guard !tag.privateUse.isEmpty else { return nil }
    }
    return current == nil ? tag : nil
  }

  /// `unicode_language_id`, with no variant repeated.
  private mutating func languageIdentifier() -> LanguageIdentifier? {
    guard let language = take(Subtag.isLanguage) else { return nil }
    let script = take(Subtag.isScript)
    let region = take(Subtag.isRegion)
    let variants = takeAll(Subtag.isVariant)
    guard Set(variants).count == variants.count else { return nil }
    return LanguageIdentifier(
      language: language, script: script, region: region, variants: variants)
  }

  /// Reads the extension after `singleton` into `tag`; false if it is not
  /// well formed.
  private mutating func extensionBody(_ singleton: String, into tag: inout LanguageTag) -> Bool {
    switch singleton {
    case "t":
      tag.transformedExtension = transformedExtension()
      return tag.transformedExtension != nil
    case "u":
      tag.unicodeExtension = unicodeExtension()
      return tag.unicodeExtension != nil
    default:
      let body = takeAll(Subtag.isOtherExtension)
      tag.otherExtensions.append(OtherExtension(singleton: Character(singleton), subtags: body))
      tag.otherExtensions.sort { $0.singleton < $1.singleton }
      return !body.isEmpty
    }
  }

  private mutating func unicodeExtension() -> UnicodeExtension? {
    let attributes = takeAll(Subtag.isThreeToEight)
    var keywords: [UnicodeKeyword] = []
    while let key = take(Subtag.isUnicodeKey) {
      keywords.append(UnicodeKeyword(key: key, value: takeAll(Subtag.isThreeToEight)))
    }
    guard !attributes.isEmpty || !keywords.isEmpty else { return nil }
    return UnicodeExtension(attributes: attributes, keywords: keywords)
  }

  private mutating func transformedExtension() -> TransformedExtension? {
    var language: LanguageIdentifier?
    if let current, Subtag.isLanguage(current) {
      guard let identifier = languageIdentifier() else { return nil }
      language = identifier
    }
    var fields: [TransformedField] = []
    while let key = take(Subtag.isTransformedKey) {
      let value = takeAll(Subtag.isThreeToEight)
      guard !value.isEmpty else { return nil }
      fields.append(TransformedField(key: key, value: value))
    }
    guard language != nil || !fields.isEmpty else { return nil }
    return TransformedExtension(language: language, fields: fields)
  }
}
