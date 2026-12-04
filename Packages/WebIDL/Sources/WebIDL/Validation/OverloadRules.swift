/// The rules on overloaded operations and constructors. https://webidl.spec.whatwg.org/#idl-overloading
struct OverloadRules: ValidationRule {
  /// Operations or constructors that overload each other.
  private struct OverloadSet {
    var description: String
    var overloads: [IDLMergedMember]
  }

  func diagnostics(in model: IDLModel) -> [IDLDiagnostic] {
    var found: [IDLDiagnostic] = []
    var sets: [OverloadSet] = []
    for interface in model.sortedInterfaces {
      sets += Self.overloadSets(interface.members, in: "interface \(interface.name)")
    }
    for namespace in model.namespaces.values.sorted(by: { $0.name < $1.name }) {
      sets += Self.overloadSets(namespace.members, in: "namespace \(namespace.name)")
    }
    let distinguishability = Distinguishability(model: model)
    for set in sets where set.overloads.count > 1 {
      found += Self.definitionProblems(set)
      found += Self.distinguishingProblems(set, model: model, distinguishability)
    }
    return found
  }

  /// Regular operations by identifier, static operations by identifier, and constructors.
  private static func overloadSets(_ members: [IDLMergedMember], in owner: String) -> [OverloadSet]
  {
    var sets: [String: OverloadSet] = [:]
    var order: [String] = []
    for merged in members {
      let key: String
      switch merged.member {
      case .constructor: key = "constructor of \(owner)"
      case .operation(let operation):
        guard let name = operation.name else { continue }
        key = "\(operation.isStatic ? "static " : "")operation \(owner).\(name)"
      default: continue
      }
      if sets[key] == nil {
        order.append(key)
        sets[key] = OverloadSet(description: key, overloads: [])
      }
      sets[key]?.overloads.append(merged)
    }
    return order.compactMap { sets[$0] }
  }

  /// "A set of overloaded operations must either contain no operations whose return type is a
  /// promise type or only contain operations whose return type is a promise type", and
  /// "operations must not be overloaded across interface, partial interface, interface mixin,
  /// and partial interface mixin definitions."
  private static func definitionProblems(_ set: OverloadSet) -> [IDLDiagnostic] {
    var found: [IDLDiagnostic] = []
    let returnsPromise = set.overloads.map { merged -> Bool in
      guard case .operation(let operation) = merged.member,
        case .promise = operation.returnType.kind
      else { return false }
      return true
    }
    if Set(returnsPromise).count > 1 {
      found.append(
        .error(
          "overload-promise-mix",
          "\(set.description): some overloads return a promise and some do not",
          at: set.overloads[1].member.location))
    }
    let first = set.overloads[0].origin
    for merged in set.overloads.dropFirst()
    where merged.origin.location != first.location {
      found.append(
        .error(
          "overload-across-definitions",
          "\(set.description) is overloaded across definitions; the first is declared at \(first.location)",
          at: merged.member.location))
    }
    return found
  }

  private static func arguments(of member: IDLMember) -> [IDLArgument] {
    switch member {
    case .constructor(let constructor): constructor.arguments
    case .operation(let operation): operation.arguments
    default: []
    }
  }

  /// Items with the same type list size must have a distinguishing argument index, with the same
  /// types and optionality before it, and not a bigint and a numeric type at it.
  /// https://webidl.spec.whatwg.org/#dfn-distinguishing-argument-index
  private static func distinguishingProblems(
    _ set: OverloadSet,
    model: IDLModel,
    _ distinguishability: Distinguishability
  ) -> [IDLDiagnostic] {
    let argumentLists = set.overloads.map { arguments(of: $0.member) }
    let resolvedLists = argumentLists.map { arguments in
      arguments.map { argument in
        var resolved = argument
        resolved.type = model.resolvingTypedefs(argument.type)
        return resolved
      }
    }
    let effective = EffectiveOverloadSet(overloads: resolvedLists)
    var found: [IDLDiagnostic] = []
    for group in effective.itemsSharingTypeListSize {
      let size = group[0].types.count
      let location = set.overloads[group[group.count - 1].callable].member.location
      guard let index = distinguishingIndex(group, size: size, distinguishability) else {
        found.append(
          .error(
            "overload-not-distinguishable",
            "\(set.description): no argument distinguishes the overloads called with "
              + "\(size) argument\(size == 1 ? "" : "s")",
            at: location))
        continue
      }
      if let problem = prefixProblem(group, before: index) {
        found.append(
          .error("overload-prefix-mismatch", "\(set.description): \(problem)", at: location))
      }
      if Self.mixesBigintAndNumeric(group, at: index) {
        found.append(
          .error(
            "overload-bigint-numeric",
            "\(set.description): a bigint and a numeric type are at the distinguishing argument index",
            at: location))
      }
    }
    return found
  }

  private static func distinguishingIndex(
    _ group: [EffectiveOverloadSet.Item],
    size: Int,
    _ distinguishability: Distinguishability
  ) -> Int? {
    (0..<size).first { index in
      group.indices.allSatisfy { first in
        group.indices.filter { $0 > first }.allSatisfy { second in
          distinguishability.areDistinguishable(
            group[first].types[index], group[second].types[index])
        }
      }
    }
  }

  /// "For each index j, where j is less than the distinguishing argument index for a given type
  /// list size, the types at index j in all of the items' type lists must be the same, and the
  /// optionality values at index j in all of the items' optionality lists must be the same."
  private static func prefixProblem(_ group: [EffectiveOverloadSet.Item], before index: Int)
    -> String?
  {
    for position in 0..<index {
      let types = Set(group.map { $0.types[position].description })
      let optionality = group.map { $0.optionality[position] }
      if types.count > 1 || optionality.contains(where: { $0 != optionality[0] }) {
        return
          "the overloads differ at argument \(position), before the argument that distinguishes them"
      }
    }
    return nil
  }

  /// https://webidl.spec.whatwg.org/#limit-bigint-numeric-overloading
  private static func mixesBigintAndNumeric(_ group: [EffectiveOverloadSet.Item], at index: Int)
    -> Bool
  {
    let kinds = group.map { $0.types[index].kind }
    let hasBigint = kinds.contains(.primitive(.bigint))
    let hasNumeric = kinds.contains {
      guard case .primitive(let primitive) = $0 else { return false }
      return primitive.isNumeric
    }
    return hasBigint && hasNumeric
  }
}
