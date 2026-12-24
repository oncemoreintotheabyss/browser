/// A Unicode BCP 47 locale identifier, UTS 35's `unicode_locale_id` without
/// its backward compatibility syntax, as ECMA-402 takes language tags.
///
/// Every subtag is kept in lowercase. `description` writes the canonical
/// case, and the extensions in order of singleton; the rest stays in the
/// order it was written until `canonicalSyntax`.
public struct LanguageTag: Hashable, Sendable {
  public var identifier: LanguageIdentifier
  public var unicodeExtension: UnicodeExtension?
  public var transformedExtension: TransformedExtension?
  /// In order of singleton.
  public var otherExtensions: [OtherExtension]
  /// The subtags after `x`, one to eight letters and digits each.
  public var privateUse: [String]

  public init(
    identifier: LanguageIdentifier,
    unicodeExtension: UnicodeExtension? = nil,
    transformedExtension: TransformedExtension? = nil,
    otherExtensions: [OtherExtension] = [],
    privateUse: [String] = []
  ) {
    self.identifier = identifier
    self.unicodeExtension = unicodeExtension
    self.transformedExtension = transformedExtension
    self.otherExtensions = otherExtensions
    self.privateUse = privateUse
  }

  /// ECMA-402's IsStructurallyValidLanguageTag: parses `string` if it is a
  /// `unicode_locale_id` with no variant repeated (in the language or in a
  /// transformed extension's) and no singleton repeated, or returns nil.
  public init?(parsing string: String) {
    guard let tag = LanguageTagParser.parse(string) else { return nil }
    self = tag
  }

  /// UTS 35's canonical syntax, the first part of ECMA-402's
  /// CanonicalizeUnicodeLocaleId: variants, attributes, keywords, and
  /// fields in order, and a keyword's value of `true` left out.
  public var canonicalSyntax: Self {
    Self(
      identifier: identifier.canonicalSyntax,
      unicodeExtension: unicodeExtension?.canonicalSyntax,
      transformedExtension: transformedExtension?.canonicalSyntax,
      otherExtensions: otherExtensions,
      privateUse: privateUse)
  }

  /// The extensions by singleton, in order.
  var extensionSubtags: [(singleton: Character, subtags: [String])] {
    var extensions = otherExtensions.map { (singleton: $0.singleton, subtags: $0.subtags) }
    if let transformedExtension {
      extensions.append((singleton: "t", subtags: transformedExtension.subtags))
    }
    if let unicodeExtension {
      extensions.append((singleton: "u", subtags: unicodeExtension.subtags))
    }
    return extensions.sorted { $0.singleton < $1.singleton }
  }
}

extension LanguageTag: CustomStringConvertible {
  public var description: String {
    var subtags = identifier.casedSubtags
    for (singleton, extensionSubtags) in extensionSubtags {
      subtags.append(String(singleton))
      subtags += extensionSubtags
    }
    if !privateUse.isEmpty {
      subtags += ["x"] + privateUse
    }
    return subtags.joined(separator: "-")
  }
}
