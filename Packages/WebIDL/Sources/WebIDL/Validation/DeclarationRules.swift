/// The rules on iterable, asynchronously iterable, maplike and setlike declarations.
/// https://webidl.spec.whatwg.org/#idl-iterable, https://webidl.spec.whatwg.org/#idl-async-iterable-declaration,
/// https://webidl.spec.whatwg.org/#idl-maplike, https://webidl.spec.whatwg.org/#idl-setlike
struct DeclarationRules: ValidationRule {
  func diagnostics(in model: IDLModel) -> [IDLDiagnostic] {
    var found: [IDLDiagnostic] = []
    for interface in model.sortedInterfaces {
      let own = interface.members.map(\.member).filter(Self.isDeclaration)
      guard let declaration = own.last else { continue }
      let chain = model.inheritanceChain(of: interface)
      let chainMembers = chain.flatMap { $0.members.map(\.member) }
      // "An interface must not have more than one iterable declaration", and so on: at most one
      // declaration of any of the four kinds across an interface and its inherited interfaces.
      if chainMembers.filter(Self.isDeclaration).count > 1 {
        found.append(
          .error(
            "declaration-conflict",
            "interface \(interface.name) and the interfaces it inherits from have more than one "
              + "iterable, async iterable, maplike or setlike declaration",
            at: declaration.location))
      }
      let supportsIndexedProperties = chainMembers.contains(where: Self.isIndexedGetter)
      if let problem = Self.indexedPropertyProblem(declaration, supportsIndexedProperties) {
        found.append(
          .error(
            "declaration-conflict", "interface \(interface.name): \(problem)",
            at: declaration.location))
      }
      for member in chainMembers where Self.isReserved(member, by: declaration) {
        found.append(
          .error(
            "declaration-reserved-name",
            "interface \(interface.name) has a member named \(member.name ?? ""), which its declaration reserves",
            at: member.location))
      }
      if case .asyncIterable(let asyncIterable) = declaration,
        asyncIterable.arguments?.contains(where: { !$0.isOptional }) == true
      {
        found.append(
          .error(
            "async-iterable-argument",
            "the arguments of an asynchronously iterable declaration must all be optional",
            at: declaration.location))
      }
    }
    return found
  }

  private static func isDeclaration(_ member: IDLMember) -> Bool {
    switch member {
    case .asyncIterable, .iterable, .maplike, .setlike: true
    default: false
    }
  }

  private static func isIndexedGetter(_ member: IDLMember) -> Bool {
    guard case .operation(let operation) = member, operation.special == .getter else {
      return false
    }
    return OperationRules.variety(of: operation) == .indexed
  }

  /// "A value iterator must only be declared on an interface that supports indexed properties",
  /// "a pair iterator must not be declared on an interface that supports indexed properties",
  /// and a maplike or setlike interface and its inherited interfaces "must not have an indexed
  /// property getter".
  private static func indexedPropertyProblem(_ declaration: IDLMember, _ supportsIndexed: Bool)
    -> String?
  {
    switch declaration {
    case .iterable(let iterable) where iterable.keyType == nil && !supportsIndexed:
      "a value iterator needs an indexed property getter"
    case .iterable(let iterable) where iterable.keyType != nil && supportsIndexed:
      "a pair iterator cannot be on an interface with an indexed property getter"
    case .maplike where supportsIndexed, .setlike where supportsIndexed:
      "a maplike or setlike interface cannot have an indexed property getter"
    default:
      nil
    }
  }

  /// Whether `member` is an attribute, constant or regular operation with a name the
  /// declaration's methods use.
  private static func isReserved(_ member: IDLMember, by declaration: IDLMember) -> Bool {
    guard let name = member.name else { return false }
    let isAttributeOrConstant: Bool
    switch member {
    case .attribute, .constant: isAttributeOrConstant = true
    case .operation(let operation) where !operation.isStatic: isAttributeOrConstant = false
    default: return false
    }
    switch declaration {
    case .asyncIterable: return ["entries", "keys", "values"].contains(name)
    case .iterable: return ["entries", "forEach", "keys", "values"].contains(name)
    case .maplike(let maplike):
      let reserved = ["entries", "forEach", "get", "has", "keys", "size", "values"]
      let readWrite =
        isAttributeOrConstant && !maplike.isReadOnly ? ["clear", "delete", "set"] : []
      return (reserved + readWrite).contains(name)
    case .setlike(let setlike):
      let reserved = ["entries", "forEach", "has", "keys", "size", "values"]
      let readWrite =
        isAttributeOrConstant && !setlike.isReadOnly ? ["add", "clear", "delete"] : []
      return (reserved + readWrite).contains(name)
    default:
      return false
    }
  }
}
