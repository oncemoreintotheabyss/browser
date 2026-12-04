/// The rules on the extended attributes applicable to types.
/// https://webidl.spec.whatwg.org/#idl-annotated-types
struct AnnotatedTypeRules: ValidationRule {
  func diagnostics(in model: IDLModel) -> [IDLDiagnostic] {
    var found: [IDLDiagnostic] = []
    for use in model.typeUses() {
      let resolved = model.resolvingTypedefs(use.type)
      var annotated: [(IDLType, [IDLExtendedAttribute])] = [
        (resolved, use.associatedExtendedAttributes(in: model))
      ]
      annotated += resolved.selfAndNestedTypes.dropFirst().map { ($0, $0.extendedAttributes) }
      for (type, attributes) in annotated {
        found += Self.problems(type: type, attributes: attributes, use: use)
      }
    }
    return found
  }

  private static func problems(
    type: IDLType,
    attributes: [IDLExtendedAttribute],
    use: TypeUse
  ) -> [IDLDiagnostic] {
    // "If type is a member type of a union type U, append each of the extended attributes
    // associated with U."
    if case .union(let members) = type.kind {
      return members.flatMap {
        problems(type: $0, attributes: attributes + $0.extendedAttributes, use: use)
      }
    }
    let names = Set(attributes.map(\.name))
    var problems: [String] = []
    let isInteger: Bool
    if case .primitive(let primitive) = type.kind {
      isInteger = primitive.isInteger
    } else {
      isInteger = false
    }
    for name in ["Clamp", "EnforceRange"] where names.contains(name) {
      // "A type that is not a potentially nullable integer type must not be associated with the
      // [Clamp] extended attribute", likewise [EnforceRange].
      if !isInteger {
        problems.append("[\(name)] needs an integer type")
      }
      // "A type annotated with the [Clamp] extended attribute must not appear in a read only
      // attribute."
      if case .attribute(isReadOnly: true, _, _) = use.position {
        problems.append("[\(name)] cannot annotate the type of a read only attribute")
      }
    }
    if names.contains("Clamp") && names.contains("EnforceRange") {
      problems.append("a type cannot be both [Clamp] and [EnforceRange]")
    }
    // "The [LegacyNullToEmptyString] extended attribute must not be associated with a type that
    // is not DOMString or USVString."
    if names.contains("LegacyNullToEmptyString")
      && type.kind != .string(.domString) && type.kind != .string(.usvString)
    {
      problems.append("[LegacyNullToEmptyString] needs DOMString or USVString")
    }
    var bufferType: IDLBufferRelatedType?
    if case .bufferRelated(let buffer) = type.kind {
      bufferType = buffer
    }
    // "A type that is not a potentially nullable buffer view type must not be associated with
    // the [AllowShared] extended attribute." Buffer view types are DataView and the typed arrays.
    if names.contains("AllowShared")
      && !(bufferType.map { $0.isTypedArray || $0 == .dataView } ?? false)
    {
      problems.append("[AllowShared] needs a buffer view type")
    }
    // "A type that is not a potentially nullable buffer source type must not be associated with
    // the [AllowResizable] extended attribute."
    if names.contains("AllowResizable") && bufferType == nil {
      problems.append("[AllowResizable] needs a buffer source type")
    }
    return problems.map {
      .error("invalid-annotated-type", "\(type) in \(use.place): \($0)", at: use.location)
    }
  }
}
