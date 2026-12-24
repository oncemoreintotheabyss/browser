/// A `unicode_locale_extensions` of UTS 35, the `-u-` extension: attributes,
/// then keywords.
public struct UnicodeExtension: Hashable, Sendable {
  /// Three to eight letters and digits each.
  public var attributes: [String]
  public var keywords: [UnicodeKeyword]

  public init(attributes: [String] = [], keywords: [UnicodeKeyword] = []) {
    self.attributes = attributes
    self.keywords = keywords
  }

  /// UTS 35's canonical syntax: attributes without repeats, in alphabetical
  /// order; only the first keyword for each key, in order of key; and a value
  /// of `true` left out.
  public var canonicalSyntax: Self {
    var attributes: [String] = []
    for attribute in self.attributes where !attributes.contains(attribute) {
      attributes.append(attribute)
    }
    var keywords: [UnicodeKeyword] = []
    for keyword in self.keywords where !keywords.contains(where: { $0.key == keyword.key }) {
      keywords.append(keyword.value == ["true"] ? UnicodeKeyword(key: keyword.key) : keyword)
    }
    return Self(attributes: attributes.sorted(), keywords: keywords.sorted { $0.key < $1.key })
  }

  /// The subtags after the singleton.
  public var subtags: [String] {
    attributes + keywords.flatMap { [$0.key] + $0.value }
  }
}

/// A `unicode_locale_extensions` keyword: a key of a letter or digit and a
/// letter, and a value of any number of subtags of three to eight letters and
/// digits.
public struct UnicodeKeyword: Hashable, Sendable {
  public var key: String
  public var value: [String]

  public init(key: String, value: [String] = []) {
    self.key = key
    self.value = value
  }
}
