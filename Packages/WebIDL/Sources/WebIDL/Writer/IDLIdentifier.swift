/// Writing identifiers so that they parse back as the same identifier.
///
/// https://webidl.spec.whatwg.org/#idl-names: an identifier's value drops one leading underscore,
/// so a name that would read as a terminal symbol, or that starts with an underscore, is written
/// with one more.
enum IDLIdentifier {
  /// `name` escaped when it would not parse as an identifier.
  static func escaped(_ name: String) -> String {
    needsEscape(name) ? "_" + name : name
  }

  /// `name` escaped, unless it is one of the `keywords` the grammar accepts in its place, such
  /// as `required` for an attribute name.
  static func escaped(_ name: String, allowing keywords: Set<String>) -> String {
    keywords.contains(name) ? name : escaped(name)
  }

  private static func needsEscape(_ name: String) -> Bool {
    name.hasPrefix("_") || TerminalSymbols.words.contains(name)
  }
}
