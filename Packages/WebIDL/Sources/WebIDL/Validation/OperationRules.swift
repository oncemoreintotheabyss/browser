/// The rules on operations and special operations. https://webidl.spec.whatwg.org/#idl-operations
struct OperationRules: ValidationRule {
  func diagnostics(in model: IDLModel) -> [IDLDiagnostic] {
    var found: [IDLDiagnostic] = []
    for declared in model.declaredMembers() {
      switch declared.member {
      case .operation(let operation):
        // "If an operation has no identifier, then it must be declared to be a special
        // operation using one of the special keywords."
        if operation.name == nil && operation.special == nil {
          found.append(
            .error(
              "unnamed-operation", "an operation of \(declared.ownerName) has no identifier",
              at: operation.location))
        }
        // "The identifier of a static operation must not be "prototype"."
        if operation.isStatic && operation.name == "prototype" {
          found.append(
            .error(
              "static-prototype", "a static operation cannot be named prototype",
              at: operation.location))
        }
        if operation.special != nil {
          found += Self.specialOperationProblems(operation)
        }
      case .attribute(let attribute) where attribute.isStatic && attribute.name == "prototype":
        // https://webidl.spec.whatwg.org/#idl-attributes
        found.append(
          .error(
            "static-prototype", "a static attribute cannot be named prototype",
            at: attribute.location))
      default:
        break
      }
    }
    for interface in model.sortedInterfaces {
      found += Self.specialOperationSetProblems(interface, model: model)
    }
    return found
  }

  /// Getters and deleters take one argument, setters two, the first an `unsigned long` for
  /// indexed properties or a `DOMString` for named ones, and "special operations declared using
  /// operations must not be variadic nor have any optional arguments."
  /// https://webidl.spec.whatwg.org/#idl-special-operations
  private static func specialOperationProblems(_ operation: IDLOperation) -> [IDLDiagnostic] {
    guard let special = operation.special else { return [] }
    let expectedCount = special == .setter ? 2 : 1
    let arguments = operation.arguments
    var problems: [String] = []
    if arguments.count != expectedCount {
      problems.append(
        "a \(special.rawValue) takes \(expectedCount) argument\(expectedCount == 1 ? "" : "s")")
    } else if variety(of: operation) == nil
      || special == .deleter && variety(of: operation) == .indexed
    {
      let allowed = special == .deleter ? "DOMString" : "unsigned long or DOMString"
      problems.append("the first argument of a \(special.rawValue) must be \(allowed)")
    }
    if arguments.contains(where: { $0.isOptional || $0.isVariadic }) {
      problems.append("a special operation cannot have optional or variadic arguments")
    }
    return problems.map { .error("invalid-special-operation", $0, at: operation.location) }
  }

  enum Variety {
    case indexed
    case named
  }

  /// Indexed or named, by the type of the first argument.
  static func variety(of operation: IDLOperation) -> Variety? {
    guard let first = operation.arguments.first, !first.type.isNullable else { return nil }
    switch first.type.kind {
    case .primitive(.unsignedLong): return .indexed
    case .string(.domString): return .named
    default: return nil
    }
  }

  /// "On a given interface, there must exist at most one named property deleter, and at most one
  /// of each variety of getter and setter. If an interface has a setter of a given variety, then
  /// it must also have a getter of that variety. If it has a named property deleter, then it must
  /// also have a named property getter." A getter an interface inherits counts: an object
  /// implementing the interface has it.
  private static func specialOperationSetProblems(
    _ interface: IDLMergedInterface,
    model: IDLModel
  ) -> [IDLDiagnostic] {
    var found: [IDLDiagnostic] = []
    var seen: [String: IDLOperation] = [:]
    for merged in interface.members {
      guard let key = specialKey(of: merged.member), case .operation(let operation) = merged.member
      else { continue }
      if seen[key] != nil {
        found.append(
          .error(
            "duplicate-special-operation", "interface \(interface.name) has two \(key)s",
            at: operation.location))
      } else {
        seen[key] = operation
      }
    }
    let inherited = Set(
      model.inheritanceChain(of: interface).flatMap {
        $0.members.compactMap { specialKey(of: $0.member) }
      })
    let pairs = [
      ("indexed setter", "indexed getter"), ("named setter", "named getter"),
      ("named deleter", "named getter"),
    ]
    for (setter, getter) in pairs {
      if let operation = seen[setter], !inherited.contains(getter) {
        found.append(
          .error(
            "missing-getter", "interface \(interface.name) has a \(setter) but no \(getter)",
            at: operation.location))
      }
    }
    return found
  }

  /// Such as `indexed getter`, for a special operation with a valid first argument.
  private static func specialKey(of member: IDLMember) -> String? {
    guard case .operation(let operation) = member, let special = operation.special,
      let variety = variety(of: operation)
    else { return nil }
    return "\(variety) \(special.rawValue)"
  }
}
