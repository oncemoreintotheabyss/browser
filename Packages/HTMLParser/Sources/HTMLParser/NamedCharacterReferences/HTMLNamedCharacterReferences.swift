/// The named character references table, for other parsers that need it: the HTML Standard
/// gives XHTML and MathML documents these names as entities
/// (https://html.spec.whatwg.org/multipage/xhtml.html#parsing-xhtml-documents).
public enum HTMLNamedCharacterReferences {
  /// What `&name;` stands for, or `nil` when the table has no such name. Only the names that
  /// end in `;` are entities, so `name` is given without it.
  public static func characters(named name: String) -> String? {
    guard !name.hasSuffix(";") else { return nil }
    return NamedCharacterReferences.replacements[name + ";"]
  }
}
