/// What the extended attributes on attributes and operations require of them.
/// https://webidl.spec.whatwg.org/#js-extended-attributes
struct AttributeRules: ValidationRule {
  func diagnostics(in model: IDLModel) -> [IDLDiagnostic] {
    var found: [IDLDiagnostic] = []
    for declared in model.declaredMembers() {
      let onNamespace = declared.owner == .namespace
      switch declared.member {
      case .attribute(let attribute):
        found += Self.problems(of: attribute, onNamespace: onNamespace, model: model).map {
          .error(
            "invalid-member-extended-attribute",
            "attribute \(declared.ownerName).\(attribute.name): \($0)", at: attribute.location)
        }
      case .operation(let operation):
        found += Self.problems(of: operation, onNamespace: onNamespace, model: model).map {
          .error(
            "invalid-member-extended-attribute",
            "operation \(declared.ownerName).\(operation.name ?? ""): \($0)", at: operation.location
          )
        }
      default:
        break
      }
    }
    return found
  }

  /// [PutForwards], [Replaceable], [LegacyLenientSetter], [SameObject], [LegacyLenientThis],
  /// [Unscopable] and [LegacyUnforgeable] on attributes.
  private static func problems(of attribute: IDLAttribute, onNamespace: Bool, model: IDLModel)
    -> [String]
  {
    let names = Set(attribute.extendedAttributes.map(\.name))
    var problems: [String] = []
    for name in ["PutForwards", "Replaceable", "LegacyLenientSetter", "SameObject"]
    where names.contains(name) {
      if !attribute.isReadOnly {
        problems.append("[\(name)] needs a read only attribute")
      }
    }
    let nonStatic = [
      "PutForwards", "Replaceable", "LegacyLenientThis", "Unscopable", "LegacyUnforgeable",
    ]
    for name in nonStatic where names.contains(name) {
      if attribute.isStatic {
        problems.append("[\(name)] cannot be on a static attribute")
      }
      if onNamespace {
        problems.append("[\(name)] cannot be on an attribute of a namespace")
      }
    }
    let setterAttributes = names.intersection(["PutForwards", "Replaceable", "LegacyLenientSetter"])
    if setterAttributes.count > 1 {
      problems.append("[PutForwards], [Replaceable] and [LegacyLenientSetter] exclude each other")
    }
    // "must not be used on anything other than a read only attribute whose type is an interface
    // type or object."
    if names.contains("SameObject") && !isInterfaceOrObject(attribute.type, model: model) {
      problems.append("[SameObject] needs an interface type or object")
    }
    if let putForwards = attribute.extendedAttributes.named("PutForwards"),
      case .identifier(let target) = putForwards.value,
      let problem = putForwardsProblem(attribute.type, target: target, model: model)
    {
      problems.append(problem)
    }
    return problems
  }

  /// "There must be another attribute B declared on J whose identifier is N."
  /// https://webidl.spec.whatwg.org/#PutForwards
  private static func putForwardsProblem(_ type: IDLType, target: String, model: IDLModel)
    -> String?
  {
    let resolved = model.resolvingTypedefs(type)
    guard case .named(let name) = resolved.kind, let interface = model.interfaces[name] else {
      return "[PutForwards] needs an interface type"
    }
    let hasTarget = model.inheritanceChain(of: interface).contains { ancestor in
      ancestor.members.contains {
        guard case .attribute(let attribute) = $0.member else { return false }
        return attribute.name == target
      }
    }
    return hasTarget ? nil : "[PutForwards=\(target)]: \(name) has no attribute \(target)"
  }

  /// [NewObject], [Default], [Unscopable] and [LegacyUnforgeable] on operations.
  private static func problems(of operation: IDLOperation, onNamespace: Bool, model: IDLModel)
    -> [String]
  {
    let names = Set(operation.extendedAttributes.map(\.name))
    var problems: [String] = []
    // "must not be used on anything other than a regular or static operation whose return type
    // is an interface type or a promise type."
    if names.contains("NewObject") {
      let resolved = model.resolvingTypedefs(operation.returnType)
      var isPromise = false
      if case .promise = resolved.kind {
        isPromise = true
      }
      if !isPromise && !isInterfaceOrObject(resolved, model: model, allowsObject: false) {
        problems.append("[NewObject] needs an interface or promise return type")
      }
    }
    for name in ["Default", "Unscopable", "LegacyUnforgeable"] where names.contains(name) {
      if operation.isStatic {
        problems.append("[\(name)] cannot be on a static operation")
      }
      if onNamespace && name != "Default" {
        problems.append("[\(name)] cannot be on an operation of a namespace")
      }
    }
    return problems
  }

  private static func isInterfaceOrObject(
    _ type: IDLType,
    model: IDLModel,
    allowsObject: Bool = true
  ) -> Bool {
    let resolved = model.resolvingTypedefs(type)
    switch resolved.kind {
    case .named(let name): return model.interfaces[name] != nil
    case .object: return allowsObject
    default: return false
    }
  }
}
