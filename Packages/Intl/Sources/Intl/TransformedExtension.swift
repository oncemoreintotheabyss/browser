/// A `transformed_extensions` of UTS 35, the `-t-` extension: the language
/// a text was transformed from, then fields.
public struct TransformedExtension: Hashable, Sendable {
  /// `tlang`, a language identifier written all in lowercase.
  public var language: LanguageIdentifier?
  public var fields: [TransformedField]

  public init(language: LanguageIdentifier? = nil, fields: [TransformedField] = []) {
    self.language = language
    self.fields = fields
  }

  /// UTS 35's canonical syntax: the language's variants and the fields in
  /// alphabetical order. A value of `true` stays, since a field must have one.
  public var canonicalSyntax: Self {
    Self(language: language?.canonicalSyntax, fields: fields.sorted { $0.key < $1.key })
  }

  /// The subtags after the singleton.
  public var subtags: [String] {
    (language?.lowercaseSubtags ?? []) + fields.flatMap { [$0.key] + $0.value }
  }
}

/// A `transformed_extensions` field: a key of a letter and a digit, and a
/// value of one or more subtags of three to eight letters and digits.
public struct TransformedField: Hashable, Sendable {
  public var key: String
  public var value: [String]

  public init(key: String, value: [String]) {
    self.key = key
    self.value = value
  }
}
