/// What an identifier used as a type refers to.
public enum IDLNamedTypeKind: String, Sendable, Codable, Hashable {
  case callbackFunction
  case callbackInterface
  case dictionary
  case enumeration
  case interface
  case typedef
}

/// Resolving the identifiers used as types.
extension IDLModel {
  /// What `name` refers to when used as a type, or `nil` when it names no definition that can be.
  public func namedTypeKind(_ name: String) -> IDLNamedTypeKind? {
    if interfaces[name] != nil {
      return .interface
    }
    if dictionaries[name] != nil {
      return .dictionary
    }
    if enumerations[name] != nil {
      return .enumeration
    }
    if typedefs[name] != nil {
      return .typedef
    }
    if callbackFunctions[name] != nil {
      return .callbackFunction
    }
    if callbackInterfaces[name] != nil {
      return .callbackInterface
    }
    return nil
  }

  /// `type` with every typedef replaced by the type it names, recursively. A nullable reference
  /// to a typedef becomes nullable, and the typedef's extended attributes join the reference's.
  /// A typedef that refers back to itself is left as it is.
  /// https://webidl.spec.whatwg.org/#idl-typedefs
  public func resolvingTypedefs(_ type: IDLType) -> IDLType {
    resolvingTypedefs(type, visiting: [])
  }

  private func resolvingTypedefs(_ type: IDLType, visiting: Set<String>) -> IDLType {
    let resolve = { (inner: IDLType) in resolvingTypedefs(inner, visiting: visiting) }
    var result = type
    switch type.kind {
    case .named(let name):
      guard let typedef = typedefs[name], !visiting.contains(name) else { return type }
      result = resolvingTypedefs(typedef.type, visiting: visiting.union([name]))
      result.isNullable = result.isNullable || type.isNullable
      result.extendedAttributes += type.extendedAttributes
      return result
    case .asyncSequence(let inner): result.kind = .asyncSequence(resolve(inner))
    case .frozenArray(let inner): result.kind = .frozenArray(resolve(inner))
    case .observableArray(let inner): result.kind = .observableArray(resolve(inner))
    case .promise(let inner): result.kind = .promise(resolve(inner))
    case .record(let key, let value): result.kind = .record(key: key, value: resolve(value))
    case .sequence(let inner): result.kind = .sequence(resolve(inner))
    case .union(let members): result.kind = .union(members.map(resolve))
    case .any, .bufferRelated, .object, .primitive, .string, .symbol, .undefined: break
    }
    return result
  }
}

/// The union type definitions of https://webidl.spec.whatwg.org/#idl-union, on types whose
/// typedefs are already resolved.
extension IDLType {
  /// https://webidl.spec.whatwg.org/#dfn-flattened-union-member-types
  public var flattenedMemberTypes: [IDLType] {
    guard case .union(let members) = kind else { return [] }
    return members.flatMap { member in
      var inner = member
      inner.isNullable = false
      inner.extendedAttributes = []
      if case .union = inner.kind {
        return inner.flattenedMemberTypes
      }
      return [inner]
    }
  }

  /// https://webidl.spec.whatwg.org/#dfn-number-of-nullable-member-types
  public var numberOfNullableMemberTypes: Int {
    guard case .union(let members) = kind else { return 0 }
    return members.reduce(0) { count, member in
      var inner = member
      inner.isNullable = false
      return count + (member.isNullable ? 1 : 0) + inner.numberOfNullableMemberTypes
    }
  }

  /// https://webidl.spec.whatwg.org/#dfn-includes-a-nullable-type
  public var includesNullableType: Bool {
    isNullable || numberOfNullableMemberTypes == 1
  }

  /// The type without its nullability and annotations.
  public var innermost: IDLType { IDLType(kind) }

  /// The types written inside this one: union members and type arguments, not this type.
  public var innerTypes: [IDLType] {
    switch kind {
    case .asyncSequence(let inner), .frozenArray(let inner), .observableArray(let inner),
      .promise(let inner), .sequence(let inner):
      [inner]
    case .record(_, let value): [value]
    case .union(let members): members
    case .any, .bufferRelated, .named, .object, .primitive, .string, .symbol, .undefined: []
    }
  }

  /// This type and every type written inside it, outermost first.
  public var selfAndNestedTypes: [IDLType] {
    [self] + innerTypes.flatMap(\.selfAndNestedTypes)
  }
}
