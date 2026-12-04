/// Which extended attributes may appear where, and with which syntax.
///
/// Extended attributes Web IDL defines are checked against
/// `ExtendedAttributeDefinition.webIDL`; those other specifications define are recognized by
/// name; any other gives a warning.
struct ExtendedAttributeRules: ValidationRule {
  func diagnostics(in model: IDLModel) -> [IDLDiagnostic] {
    var found: [IDLDiagnostic] = []
    for occurrence in model.extendedAttributeOccurrences() {
      let attribute = occurrence.attribute
      // Already reported by the parser.
      if case .unrecognized = attribute.value {
        continue
      }
      guard let definition = ExtendedAttributeDefinition.webIDL[attribute.name] else {
        if let replacement = ExtendedAttributeDefinition.renamed[attribute.name] {
          found.append(
            .error(
              "renamed-extended-attribute", "[\(attribute.name)] is now \(replacement)",
              at: attribute.location))
        } else if !ExtendedAttributeDefinition.definedElsewhere.contains(attribute.name) {
          found.append(
            .warning(
              "unknown-extended-attribute", "[\(attribute.name)] is not a known extended attribute",
              at: attribute.location))
        }
        continue
      }
      // https://webidl.spec.whatwg.org/#extended-attributes-applicable-to-types
      let isTypeAttributeOnItsType = definition.targets == [.type] && occurrence.passesToType
      if !definition.targets.contains(occurrence.target) && !isTypeAttributeOnItsType {
        found.append(
          .error(
            "extended-attribute-target",
            "[\(attribute.name)] cannot appear on this construct: \(occurrence.target.rawValue)",
            at: attribute.location))
      }
      if !(attribute.value.syntax.map(definition.syntaxes.contains) ?? false) {
        let allowed = definition.syntaxes.map(\.rawValue).sorted().joined(separator: " or ")
        found.append(
          .error(
            "extended-attribute-syntax", "[\(attribute.name)] takes \(allowed)",
            at: attribute.location))
      }
    }
    return found
  }
}
