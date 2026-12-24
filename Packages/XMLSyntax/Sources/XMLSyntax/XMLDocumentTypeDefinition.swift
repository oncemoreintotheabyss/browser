/// What the internal subset declared, as far as a processor that reads no external markup
/// may use it (https://www.w3.org/TR/xml/#proc-types).
struct XMLDocumentTypeDefinition {
  /// General entities, by name. The first declaration of a name binds it.
  var generalEntities: [String: XMLEntityDeclaration] = [:]
  /// Parameter entities, by name.
  var parameterEntities: [String: XMLEntityDeclaration] = [:]
  /// Whether the declaration names an external subset, which is never read.
  var hasExternalSubset = false
  /// The HTML Standard's named character references, when the external subset's public
  /// identifier is one that declares them. The internal subset's declarations come first.
  var externalCharacterReferences: (any XMLNamedCharacterReferences)?
  /// Whether the internal subset refers to a parameter entity.
  var hasParameterEntityReferences = false
  /// Whether a reference to an external parameter entity, which is never read, or to an
  /// undeclared one, came before: after one, entity and attribute-list declarations are not
  /// processed, since what was skipped could have declared them first.
  var hasSkippedDeclarations = false

  /// Whether a reference to an undeclared entity is a well-formedness error: in a document
  /// whose declarations were all read, or that says it is standalone
  /// (https://www.w3.org/TR/xml/#wf-entdeclared).
  func requiresDeclaredEntities(isStandalone: Bool) -> Bool {
    isStandalone || (!hasExternalSubset && !hasParameterEntityReferences)
  }

  /// Declared attributes, by element name, in the order declared.
  var attributeDeclarations: [String: [XMLAttributeDeclaration]] = [:]

  /// Records an attribute declaration, unless an earlier one declared the same attribute of
  /// the element or declarations are no longer processed
  /// (https://www.w3.org/TR/xml/#attdecls).
  mutating func declare(_ attribute: XMLAttributeDeclaration, of element: String) {
    guard !hasSkippedDeclarations else { return }
    var declarations = attributeDeclarations[element, default: []]
    guard !declarations.contains(where: { $0.name == attribute.name }) else { return }
    declarations.append(attribute)
    attributeDeclarations[element] = declarations
  }

  /// Records an entity declaration, unless an earlier one bound the name or declarations
  /// are no longer processed.
  mutating func declare(_ entity: XMLEntityDeclaration, isParameter: Bool) {
    guard !hasSkippedDeclarations else { return }
    if isParameter {
      if parameterEntities[entity.name] == nil { parameterEntities[entity.name] = entity }
    } else {
      if generalEntities[entity.name] == nil { generalEntities[entity.name] = entity }
    }
  }
}
