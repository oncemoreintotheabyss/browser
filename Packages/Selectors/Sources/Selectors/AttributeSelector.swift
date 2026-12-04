/// An attribute selector: Selectors Level 4, section 6.
public struct AttributeSelector: Sendable, Hashable {
  /// How the attribute's value is compared with the selector's value.
  public enum Matcher: Sendable, Hashable {
    /// `[name|=value]`: the value itself, or the value followed by `-`.
    case dashMatch
    /// `[name=value]`: exactly the value.
    case equals
    /// `[name~=value]`: one of the whitespace-separated words.
    case includes
    /// `[name^=value]`: starts with the value.
    case prefix
    /// `[name*=value]`: contains the value.
    case substring
    /// `[name$=value]`: ends with the value.
    case suffix
  }

  /// The flag before the closing bracket (section 6.3).
  public enum CaseSensitivity: Sendable, Hashable {
    /// No flag: the document language decides. HTML compares the values of
    /// a fixed list of attributes without regard to ASCII case.
    case documentLanguage
    /// `i`: ASCII case-insensitive.
    case insensitive
    /// `s`: case-sensitive.
    case sensitive
  }

  /// The comparison of an attribute selector that has one.
  public struct Comparison: Sendable, Hashable {
    public var matcher: Matcher
    public var value: String
    public var caseSensitivity: CaseSensitivity

    public init(matcher: Matcher, value: String, caseSensitivity: CaseSensitivity) {
      self.matcher = matcher
      self.value = value
      self.caseSensitivity = caseSensitivity
    }
  }

  /// The attribute's namespace. Never
  /// ``SelectorNamespace/unprefixed(defaultNamespace:)``: an attribute
  /// written without a prefix is in no namespace.
  public var namespace: SelectorNamespace

  /// The attribute's local name.
  public var name: SelectorName

  /// What the attribute's value is compared with, or `nil` for `[name]`,
  /// which only asks that the attribute be present.
  public var comparison: Comparison?

  public init(namespace: SelectorNamespace, name: SelectorName, comparison: Comparison?) {
    self.namespace = namespace
    self.name = name
    self.comparison = comparison
  }
}
