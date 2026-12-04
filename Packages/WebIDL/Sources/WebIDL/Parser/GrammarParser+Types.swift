/// Types.
extension GrammarParser {
  /// https://webidl.spec.whatwg.org/#prod-TypeWithExtendedAttributes
  mutating func parseTypeWithExtendedAttributes() throws(IDLSyntaxError) -> IDLType {
    let extendedAttributes = try parseExtendedAttributeList()
    var type = try parseType()
    type.extendedAttributes = extendedAttributes
    return type
  }

  /// https://webidl.spec.whatwg.org/#prod-Type
  /// and https://webidl.spec.whatwg.org/#prod-SingleType
  mutating func parseType() throws(IDLSyntaxError) -> IDLType {
    if at("(") {
      return try parseUnionType()
    }
    if consume("any") {
      return IDLType(.any)
    }
    if at("Promise") {
      return try parsePromiseType()
    }
    return try parseDistinguishableType()
  }

  /// `UnionType Null`. https://webidl.spec.whatwg.org/#prod-UnionType
  /// and https://webidl.spec.whatwg.org/#prod-UnionMemberTypes
  private mutating func parseUnionType() throws(IDLSyntaxError) -> IDLType {
    try expect("(")
    var members = [try parseUnionMemberType()]
    try expect("or")
    members.append(try parseUnionMemberType())
    while consume("or") {
      members.append(try parseUnionMemberType())
    }
    try expect(")")
    return IDLType(.union(members), isNullable: parseNull())
  }

  /// https://webidl.spec.whatwg.org/#prod-UnionMemberType
  private mutating func parseUnionMemberType() throws(IDLSyntaxError) -> IDLType {
    if at("(") {
      return try parseUnionType()
    }
    let extendedAttributes = try parseExtendedAttributeList()
    var type = try parseDistinguishableType()
    type.extendedAttributes = extendedAttributes
    return type
  }

  /// https://webidl.spec.whatwg.org/#prod-DistinguishableType
  private mutating func parseDistinguishableType() throws(IDLSyntaxError) -> IDLType {
    let kind = try parseDistinguishableTypeKind()
    return IDLType(kind, isNullable: parseNull())
  }

  /// A `DistinguishableType` without its `Null`.
  private mutating func parseDistinguishableTypeKind() throws(IDLSyntaxError) -> IDLType.Kind {
    if current.kind == .identifier {
      return .named(try expectIdentifier())
    }
    if let stringType = IDLStringType(rawValue: current.text), current.kind == .symbol {
      advance()
      return .string(stringType)
    }
    // https://webidl.spec.whatwg.org/#prod-BufferRelatedType
    if let bufferType = IDLBufferRelatedType(rawValue: current.text), current.kind == .symbol {
      advance()
      return .bufferRelated(bufferType)
    }
    switch current.kind == .symbol ? current.text : "" {
    case "FrozenArray": return .frozenArray(try parseTypeArgument())
    case "ObservableArray": return .observableArray(try parseTypeArgument())
    case "async_sequence": return .asyncSequence(try parseTypeArgument())
    case "object":
      advance()
      return .object
    case "record": return try parseRecordType()
    case "sequence": return .sequence(try parseTypeArgument())
    case "symbol":
      advance()
      return .symbol
    case "undefined":
      advance()
      return .undefined
    default: return .primitive(try parsePrimitiveType())
    }
  }

  /// The keyword of a generic type and its `"<" TypeWithExtendedAttributes ">"`.
  private mutating func parseTypeArgument() throws(IDLSyntaxError) -> IDLType {
    advance()
    try expect("<")
    let type = try parseTypeWithExtendedAttributes()
    try expect(">")
    return type
  }

  /// https://webidl.spec.whatwg.org/#prod-PromiseType
  private mutating func parsePromiseType() throws(IDLSyntaxError) -> IDLType {
    try expect("Promise")
    try expect("<")
    let type = try parseType()
    try expect(">")
    return IDLType(.promise(type))
  }

  /// https://webidl.spec.whatwg.org/#prod-RecordType
  /// and https://webidl.spec.whatwg.org/#prod-StringType
  private mutating func parseRecordType() throws(IDLSyntaxError) -> IDLType.Kind {
    try expect("record")
    try expect("<")
    guard current.kind == .symbol, let key = IDLStringType(rawValue: current.text) else {
      throw unexpected(expected: "a string type")
    }
    advance()
    try expect(",")
    let value = try parseTypeWithExtendedAttributes()
    try expect(">")
    return .record(key: key, value: value)
  }

  /// https://webidl.spec.whatwg.org/#prod-Null
  private mutating func parseNull() -> Bool {
    consume("?")
  }
}
