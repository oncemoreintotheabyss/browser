/// A `unicode_language_id` of UTS 35 in its BCP 47 form: a language subtag,
/// then an optional script and region, then variants. Every subtag is kept
/// in lowercase; `description` writes the canonical case.
public struct LanguageIdentifier: Hashable, Sendable {
  /// Two or three, or five to eight, letters.
  public var language: String
  /// Four letters.
  public var script: String?
  /// Two letters or three digits.
  public var region: String?
  /// Five to eight letters and digits, or a digit and three more.
  public var variants: [String]

  public init(
    language: String, script: String? = nil, region: String? = nil, variants: [String] = []
  ) {
    self.language = language
    self.script = script
    self.region = region
    self.variants = variants
  }

  /// The same identifier with its variants in alphabetical order.
  public var canonicalSyntax: Self {
    var copy = self
    copy.variants.sort()
    return copy
  }

  /// The subtags in canonical case: a titlecase script and an uppercase
  /// region, the rest lowercase.
  public var casedSubtags: [String] {
    var subtags = [language]
    if let script {
      subtags.append(script.prefix(1).uppercased() + script.dropFirst())
    }
    if let region {
      subtags.append(region.uppercased())
    }
    return subtags + variants
  }

  /// The subtags all in lowercase, as a transformed extension's `tlang`
  /// writes them.
  public var lowercaseSubtags: [String] {
    [language] + [script, region].compactMap(\.self) + variants
  }
}

extension LanguageIdentifier: CustomStringConvertible {
  public var description: String { casedSubtags.joined(separator: "-") }
}
