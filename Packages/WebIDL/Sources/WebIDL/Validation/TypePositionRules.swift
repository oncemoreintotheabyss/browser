/// The rules on which types may be written where.
struct TypePositionRules: ValidationRule {
  func diagnostics(in model: IDLModel) -> [IDLDiagnostic] {
    var found: [IDLDiagnostic] = []
    for use in model.typeUses() {
      let resolved = model.resolvingTypedefs(use.type)
      if let problem = Self.positionProblem(resolved, use.position, model: model) {
        found.append(
          .error(problem.rule, "\(use.type) in \(use.place): \(problem.message)", at: use.location))
      }
      found += Self.arrayPlacementProblems(use, resolved: resolved)
    }
    return found
  }

  private struct Problem {
    var rule: String
    var message: String
  }

  private static func positionProblem(
    _ type: IDLType,
    _ position: TypeUse.Position,
    model: IDLModel
  ) -> Problem? {
    let isDictionary = Distinguishability(model: model).isDictionary
    let members = type.flattenedMemberTypes.isEmpty ? [type] : type.flattenedMemberTypes
    switch position {
    case .argument, .dictionaryMember:
      // https://webidl.spec.whatwg.org/#idl-undefined
      if members.contains(where: { $0.kind == .undefined }) {
        return Problem(
          rule: "invalid-undefined",
          message: "undefined cannot be the type of an argument or dictionary member")
      }
      // https://webidl.spec.whatwg.org/#idl-operations, https://webidl.spec.whatwg.org/#idl-dictionaries
      if type.isNullable && isDictionary(type) {
        return Problem(
          rule: "nullable-dictionary", message: "a dictionary type cannot be nullable here")
      }
    case .attribute(let isReadOnly, _, _):
      // https://webidl.spec.whatwg.org/#idl-attributes
      if members.contains(where: { Self.isForbiddenAttributeType($0, isDictionary: isDictionary) })
      {
        return Problem(
          rule: "invalid-attribute-type",
          message: "an attribute cannot have a sequence, async sequence, dictionary or record type")
      }
      if case .promise = type.kind, !isReadOnly {
        return Problem(
          rule: "invalid-attribute-type",
          message: "an attribute of a promise type must be read only")
      }
    case .callbackReturn, .constant, .declaration, .operationReturn, .typedef:
      break
    }
    return nil
  }

  private static func isForbiddenAttributeType(
    _ type: IDLType,
    isDictionary: (IDLType) -> Bool
  ) -> Bool {
    switch type.kind {
    case .asyncSequence, .record, .sequence: true
    default: isDictionary(type)
    }
  }

  /// "Frozen array types must only be used as the type of regular attributes or static
  /// attributes defined on an interface", and "observable array types must only be used as the
  /// type of regular attributes defined on an interface."
  /// https://webidl.spec.whatwg.org/#idl-frozen-array,
  /// https://webidl.spec.whatwg.org/#idl-observable-array
  private static func arrayPlacementProblems(_ use: TypeUse, resolved: IDLType) -> [IDLDiagnostic] {
    var allowsFrozenArray = false
    var allowsObservableArray = false
    if case .attribute(_, let isStatic, let onInterface) = use.position, onInterface {
      allowsFrozenArray = true
      allowsObservableArray = !isStatic
    }
    var found: [IDLDiagnostic] = []
    for (index, type) in resolved.selfAndNestedTypes.enumerated() {
      let isTopLevel = index == 0
      switch type.kind {
      case .frozenArray where !(isTopLevel && allowsFrozenArray):
        found.append(
          .error(
            "invalid-frozen-array",
            "\(type) in \(use.place): only the type of an attribute can be a frozen array",
            at: use.location))
      case .observableArray where !(isTopLevel && allowsObservableArray):
        found.append(
          .error(
            "invalid-observable-array",
            "\(type) in \(use.place): only the type of a regular attribute can be an observable array",
            at: use.location))
      default:
        break
      }
    }
    return found
  }
}
