extension LanguageTag {
  /// ECMA-402's CanonicalizeUnicodeLocaleId: UTS 35's canonical form, with
  /// the aliases in CLDR's data replaced (Annex C) and then the canonical
  /// syntax.
  public var canonicalized: Self {
    replacingAliases(.standard).canonicalSyntax
  }

  func replacingAliases(_ data: AliasData) -> Self {
    var tag = self
    tag.identifier = identifier.replacingAliases(data)
    tag.unicodeExtension = unicodeExtension?.replacingAliases(data)
    tag.transformedExtension = transformedExtension?.replacingAliases(data)
    return tag
  }
}

extension UnicodeExtension {
  /// Each keyword's value replaced by its preferred value: from the BCP 47
  /// data, or for `rg` and `sd` from subdivisionAlias.
  func replacingAliases(_ data: AliasData) -> Self {
    var copy = self
    copy.keywords = keywords.map { keyword in
      let value = keyword.value.joined(separator: "-")
      let replacement =
        ["rg", "sd"].contains(keyword.key)
        ? data.subdivisions[value] : data.extensionValues["u \(keyword.key) \(value)"]
      guard let replacement else { return keyword }
      return UnicodeKeyword(
        key: keyword.key, value: replacement.split(separator: "-").map(String.init))
    }
    return copy
  }
}

extension TransformedExtension {
  /// The source language's aliases replaced, and each field's value
  /// replaced by its preferred value from the BCP 47 data.
  func replacingAliases(_ data: AliasData) -> Self {
    var copy = self
    copy.language = language?.replacingAliases(data)
    copy.fields = fields.map { field in
      let value = field.value.joined(separator: "-")
      guard let replacement = data.extensionValues["t \(field.key) \(value)"] else { return field }
      return TransformedField(
        key: field.key, value: replacement.split(separator: "-").map(String.init))
    }
    return copy
  }
}
