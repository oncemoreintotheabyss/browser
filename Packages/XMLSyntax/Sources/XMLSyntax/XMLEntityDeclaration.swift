/// An entity the internal subset declares (https://www.w3.org/TR/xml/#sec-entity-decl).
struct XMLEntityDeclaration: Equatable {
  /// What the entity stands for.
  enum Definition: Equatable {
    /// An internal entity: its replacement text, with character references already replaced
    /// and entity references left as written.
    case replacementText(String)
    /// An external entity, which XMLSyntax never loads: parsed, or unparsed when it names a
    /// notation.
    case external(systemIdentifier: String, notation: String?)
  }

  var name: String
  var definition: Definition
}
