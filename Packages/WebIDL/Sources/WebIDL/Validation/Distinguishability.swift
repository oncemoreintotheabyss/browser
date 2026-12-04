/// Whether two types are distinguishable: https://webidl.spec.whatwg.org/#dfn-distinguishable.
/// Both types must have their typedefs resolved.
struct Distinguishability {
  /// The rows and columns of the specification's distinguishability table.
  enum Category: Int, Comparable {
    case undefined
    case boolean
    case numeric
    case bigint
    case string
    case object
    case symbol
    case interfaceLike
    case callbackFunction
    case dictionaryLike
    case asyncSequence
    case sequenceLike

    static func < (left: Self, right: Self) -> Bool { left.rawValue < right.rawValue }
  }

  let model: IDLModel

  func areDistinguishable(_ first: IDLType, _ second: IDLType) -> Bool {
    // Step 1.
    if first.includesNullableType && excludesNullable(second)
      || second.includesNullableType && excludesNullable(first)
    {
      return false
    }
    // Steps 2 and 3.
    if case .union(let members) = first.kind {
      return members.allSatisfy { areDistinguishable($0, second) }
    }
    if case .union(let members) = second.kind {
      return members.allSatisfy { areDistinguishable(first, $0) }
    }
    // Step 4.
    guard let firstCategory = category(of: first), let secondCategory = category(of: second) else {
      return isUnknown(first) || isUnknown(second)
    }
    return areDistinguishable(first, firstCategory, second, secondCategory)
  }

  /// Whether a type that includes a nullable type is never distinguishable from `type`: it
  /// includes one too, is a dictionary, or is a union with a dictionary in it.
  private func excludesNullable(_ type: IDLType) -> Bool {
    type.includesNullableType || isDictionary(type)
      || type.flattenedMemberTypes.contains { isDictionary($0) }
  }

  func isDictionary(_ type: IDLType) -> Bool {
    guard case .named(let name) = type.kind else { return false }
    return model.dictionaries[name] != nil
  }

  /// An identifier that names no definition, which is reported elsewhere; it is taken as
  /// distinguishable from everything so it gives no further errors.
  private func isUnknown(_ type: IDLType) -> Bool {
    guard case .named(let name) = type.kind else { return false }
    return model.namedTypeKind(name) == nil
  }

  private func areDistinguishable(
    _ first: IDLType,
    _ firstCategory: Category,
    _ second: IDLType,
    _ secondCategory: Category
  ) -> Bool {
    let low = min(firstCategory, secondCategory)
    let high = max(firstCategory, secondCategory)
    switch (low, high) {
    case (.interfaceLike, .interfaceLike):
      return areUnrelatedInterfaceLikes(first, second)
    case (.callbackFunction, .dictionaryLike):
      let callback = firstCategory == .callbackFunction ? first : second
      return !treatsNonObjectAsNull(callback)
    default:
      return Self.marks[low]?.contains(high) ?? false
    }
  }

  /// The "●" and lettered entries of the table above its diagonal, other than (a) and (c).
  private static let marks: [Category: Set<Category>] = [
    .undefined: [
      .boolean, .numeric, .bigint, .string, .object, .symbol, .interfaceLike, .callbackFunction,
      .asyncSequence, .sequenceLike,
    ],
    .boolean: [
      .numeric, .bigint, .string, .object, .symbol, .interfaceLike, .callbackFunction,
      .dictionaryLike, .asyncSequence, .sequenceLike,
    ],
    .numeric: [
      .bigint, .string, .object, .symbol, .interfaceLike, .callbackFunction, .dictionaryLike,
      .asyncSequence, .sequenceLike,
    ],
    .bigint: [
      .string, .object, .symbol, .interfaceLike, .callbackFunction, .dictionaryLike,
      .asyncSequence, .sequenceLike,
    ],
    .string: [
      .object, .symbol, .interfaceLike, .callbackFunction, .dictionaryLike, .asyncSequence,
      .sequenceLike,
    ],
    .object: [.symbol],
    .symbol: [.interfaceLike, .callbackFunction, .dictionaryLike, .asyncSequence, .sequenceLike],
    .interfaceLike: [.callbackFunction, .dictionaryLike, .asyncSequence, .sequenceLike],
    .callbackFunction: [.asyncSequence, .sequenceLike],
    .dictionaryLike: [.asyncSequence, .sequenceLike],
  ]

  /// (a): "The two identified interface-like types are not the same, and no single platform
  /// object implements both interface-like types." An object implements an interface and every
  /// interface it inherits from.
  private func areUnrelatedInterfaceLikes(_ first: IDLType, _ second: IDLType) -> Bool {
    guard case .named(let firstName) = first.kind, case .named(let secondName) = second.kind,
      let firstInterface = model.interfaces[firstName],
      let secondInterface = model.interfaces[secondName]
    else { return first.kind != second.kind }
    let firstChain = model.inheritanceChain(of: firstInterface).map(\.name)
    let secondChain = model.inheritanceChain(of: secondInterface).map(\.name)
    return !firstChain.contains(secondName) && !secondChain.contains(firstName)
  }

  /// (c) needs the callback function to lack [LegacyTreatNonObjectAsNull].
  private func treatsNonObjectAsNull(_ type: IDLType) -> Bool {
    guard case .named(let name) = type.kind else { return false }
    return model.callbackFunctions[name]?.extendedAttributes.named("LegacyTreatNonObjectAsNull")
      != nil
  }

  /// The category of a type that is not a union, or `nil` for `any`, promise types, observable
  /// array types and unknown identifiers, which the table does not list.
  func category(of type: IDLType) -> Category? {
    switch type.kind {
    case .any, .observableArray, .promise, .union: return nil
    case .asyncSequence: return .asyncSequence
    case .bufferRelated: return .interfaceLike
    case .frozenArray, .sequence: return .sequenceLike
    case .named(let name): return category(ofNamed: name)
    case .object: return .object
    case .primitive(let primitive):
      switch primitive {
      case .bigint: return .bigint
      case .boolean: return .boolean
      default: return .numeric
      }
    case .record: return .dictionaryLike
    case .string: return .string
    case .symbol: return .symbol
    case .undefined: return .undefined
    }
  }

  private func category(ofNamed name: String) -> Category? {
    switch model.namedTypeKind(name) {
    case .callbackFunction: .callbackFunction
    case .callbackInterface, .dictionary: .dictionaryLike
    case .enumeration: .string
    case .interface: .interfaceLike
    case .typedef, nil: nil
    }
  }
}
