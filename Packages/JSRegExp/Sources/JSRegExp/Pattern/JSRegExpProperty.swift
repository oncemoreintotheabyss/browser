/// The Unicode property of a `\p{...}` escape, by its canonical name (22.2.2.9.7
/// UnicodeMatchProperty and 22.2.2.9.8 UnicodeMatchPropertyValue).
///
/// Names are the canonical spellings of `PropertyAliases.txt` and `PropertyValueAliases.txt`, so
/// `\p{Lu}`, `\p{gc=Lu}`, and `\p{General_Category=Uppercase_Letter}` are all
/// `.generalCategory("Uppercase_Letter")`.
public enum JSRegExpProperty: Sendable, Hashable {
  /// A General_Category value, which may be a group such as `Letter`.
  case generalCategory(String)
  /// A Script value.
  case script(String)
  /// A Script_Extensions value, named as a Script.
  case scriptExtensions(String)
  /// A binary property of Table 66, such as `Alphabetic` or `Any`.
  case binary(String)
  /// A binary property of strings of Table 67, such as `RGI_Emoji`, only with `v`.
  case ofStrings(String)
}
