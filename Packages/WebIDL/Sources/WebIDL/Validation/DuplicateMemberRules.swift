/// Identifiers that must be unique: members of one definition, dictionary members along the
/// inheritance chain, enumeration values, and arguments of one operation.
struct DuplicateMemberRules: ValidationRule {
  func diagnostics(in model: IDLModel) -> [IDLDiagnostic] {
    var found: [IDLDiagnostic] = []
    for interface in model.sortedInterfaces {
      found += Self.duplicates(
        in: interface.members.map(\.member), of: "interface \(interface.name)")
    }
    for mixin in model.interfaceMixins.values.sorted(by: { $0.name < $1.name }) {
      found += Self.duplicates(in: mixin.members.map(\.member), of: "interface mixin \(mixin.name)")
    }
    for namespace in model.namespaces.values.sorted(by: { $0.name < $1.name }) {
      found += Self.duplicates(
        in: namespace.members.map(\.member), of: "namespace \(namespace.name)")
    }
    for interface in model.callbackInterfaces.values.sorted(by: { $0.name < $1.name }) {
      found += Self.duplicates(in: interface.members, of: "callback interface \(interface.name)")
    }
    for dictionary in model.sortedDictionaries {
      found += Self.duplicateDictionaryMembers(of: dictionary, in: model)
    }
    for enumeration in model.enumerations.values.sorted(by: { $0.name < $1.name }) {
      // https://webidl.spec.whatwg.org/#idl-enums
      for value in Self.repeated(enumeration.values) {
        found.append(
          .error(
            "duplicate-enum-value", "enumeration \(enumeration.name) lists \"\(value)\" twice",
            at: enumeration.location))
      }
    }
    for argumentList in Self.argumentLists(in: model) {
      // https://webidl.spec.whatwg.org/#idl-operations
      for name in Self.repeated(argumentList.map(\.name)) {
        let location = argumentList.last { $0.name == name }?.location ?? argumentList[0].location
        found.append(.error("duplicate-argument", "two arguments are named \(name)", at: location))
      }
    }
    return found
  }

  /// "The identifier of a constant must not be the same as the identifier of another interface
  /// member", likewise for attributes, and an operation's must not be the same as a constant's or
  /// an attribute's. Operations may share an identifier: they are overloads.
  /// https://webidl.spec.whatwg.org/#idl-constants, https://webidl.spec.whatwg.org/#idl-attributes
  private static func duplicates(in members: [IDLMember], of owner: String) -> [IDLDiagnostic] {
    var found: [IDLDiagnostic] = []
    var firstByName: [String: IDLMember] = [:]
    for member in members {
      guard let name = member.name else { continue }
      guard let first = firstByName[name] else {
        firstByName[name] = member
        continue
      }
      if case .operation = member, case .operation = first {
        continue
      }
      found.append(
        .error(
          "duplicate-member", "\(owner) already has a member named \(name), at \(first.location)",
          at: member.location))
    }
    return found
  }

  /// "The identifier of a dictionary member must not be the same as that of another dictionary
  /// member defined on the dictionary or on that dictionary's inherited dictionaries."
  /// https://webidl.spec.whatwg.org/#idl-dictionaries
  private static func duplicateDictionaryMembers(
    of dictionary: IDLDictionary,
    in model: IDLModel
  ) -> [IDLDiagnostic] {
    var found: [IDLDiagnostic] = []
    var seen: [String: SourceLocation] = [:]
    for ancestor in model.inheritanceChain(of: dictionary).dropFirst() {
      for member in ancestor.members where seen[member.name] == nil {
        seen[member.name] = member.location
      }
    }
    for member in dictionary.members {
      if let first = seen[member.name] {
        found.append(
          .error(
            "duplicate-member",
            "dictionary \(dictionary.name) already has a member named \(member.name), at \(first)",
            at: member.location))
      } else {
        seen[member.name] = member.location
      }
    }
    return found
  }

  private static func repeated(_ values: [String]) -> [String] {
    var seen: Set<String> = []
    return values.filter { !seen.insert($0).inserted }
  }

  /// The argument lists of every operation, constructor and callback function.
  private static func argumentLists(in model: IDLModel) -> [[IDLArgument]] {
    var lists = model.callbackFunctions.values.sorted { $0.name < $1.name }.map(\.arguments)
    for declared in model.declaredMembers() {
      switch declared.member {
      case .constructor(let constructor): lists.append(constructor.arguments)
      case .operation(let operation): lists.append(operation.arguments)
      default: break
      }
    }
    return lists.filter { !$0.isEmpty }
  }
}
