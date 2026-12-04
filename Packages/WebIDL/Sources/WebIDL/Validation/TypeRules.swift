/// The rules every type must follow wherever it is written: identifiers name a definition,
/// nullable types and union types are well formed. https://webidl.spec.whatwg.org/#idl-types
struct TypeRules: ValidationRule {
  func diagnostics(in model: IDLModel) -> [IDLDiagnostic] {
    var found: [IDLDiagnostic] = []
    let distinguishability = Distinguishability(model: model)
    for use in model.typeUses() {
      for type in use.type.selfAndNestedTypes {
        if case .named(let name) = type.kind, model.namedTypeKind(name) == nil {
          found.append(
            .error("unknown-type", "\(name), in \(use.place), names no type", at: use.location))
        }
        if type.isNullable, let problem = Self.nullableProblem(type, model: model) {
          found.append(
            .error("invalid-nullable", "\(type) in \(use.place): \(problem)", at: use.location))
        }
        if case .union = type.kind {
          let resolved = model.resolvingTypedefs(type)
          found += Self.unionProblems(resolved, distinguishability).map {
            .error("invalid-union", "\(type) in \(use.place): \($0)", at: use.location)
          }
        }
        if case .frozenArray(let element) = model.resolvingTypedefs(type).kind,
          Self.isForbiddenFrozenArrayElement(model.resolvingTypedefs(element), model: model)
        {
          found.append(
            .error(
              "invalid-frozen-array", "\(type) in \(use.place): the element type is not allowed",
              at: use.location))
        }
      }
    }
    return found
  }

  /// Why a nullable type is not allowed, or `nil`.
  /// https://webidl.spec.whatwg.org/#idl-nullable-type
  private static func nullableProblem(_ type: IDLType, model: IDLModel) -> String? {
    var inner = type
    inner.isNullable = false
    inner.extendedAttributes = []
    let resolved = model.resolvingTypedefs(inner)
    if resolved.isNullable {
      return "the inner type is already nullable"
    }
    switch resolved.kind {
    case .any: return "any cannot be nullable"
    case .observableArray: return "an observable array type cannot be nullable"
    case .promise: return "a promise type cannot be nullable"
    case .union:
      if resolved.numberOfNullableMemberTypes > 0 {
        return "the union already includes a nullable type"
      }
      if resolved.flattenedMemberTypes.contains(where: {
        Distinguishability(model: model).isDictionary($0)
      }) {
        return "a union with a dictionary type cannot be nullable"
      }
      return nil
    default:
      return nil
    }
  }

  /// https://webidl.spec.whatwg.org/#idl-union
  private static func unionProblems(
    _ union: IDLType,
    _ distinguishability: Distinguishability
  ) -> [String] {
    var problems: [String] = []
    let flattened = union.flattenedMemberTypes
    if flattened.contains(where: { $0.kind == .any }) {
      problems.append("any cannot be a union member type")
    }
    let nullableCount = union.numberOfNullableMemberTypes
    if nullableCount > 1 {
      problems.append("more than one member type is nullable")
    } else if nullableCount == 1 && flattened.contains(where: distinguishability.isDictionary) {
      problems.append("a member type is nullable and another is a dictionary")
    }
    for (index, first) in flattened.enumerated() {
      for second in flattened[(index + 1)...]
      where !distinguishability.areDistinguishable(first, second) {
        problems.append("\(first) and \(second) are not distinguishable")
      }
    }
    return problems
  }

  /// "The parameterized type T must not be a dictionary type, sequence type, record type, or
  /// observable array type." https://webidl.spec.whatwg.org/#idl-frozen-array
  private static func isForbiddenFrozenArrayElement(_ element: IDLType, model: IDLModel) -> Bool {
    switch element.kind {
    case .named(let name): model.dictionaries[name] != nil
    case .observableArray, .record, .sequence: true
    default: false
    }
  }
}
