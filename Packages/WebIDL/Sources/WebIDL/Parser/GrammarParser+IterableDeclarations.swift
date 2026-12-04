/// Iterable, asynchronously iterable, maplike and setlike declarations.
extension GrammarParser {
  /// https://webidl.spec.whatwg.org/#prod-Iterable
  mutating func parseIterable(
    extendedAttributes: [IDLExtendedAttribute]
  ) throws(IDLSyntaxError) -> IDLIterable {
    let location = try expect("iterable").location
    let (keyType, valueType) = try parseOneOrTwoTypeArguments()
    try expect(";")
    return IDLIterable(
      keyType: keyType,
      valueType: valueType,
      extendedAttributes: extendedAttributes,
      location: location
    )
  }

  /// https://webidl.spec.whatwg.org/#prod-AsyncIterable
  /// and https://webidl.spec.whatwg.org/#prod-OptionalArgumentList
  mutating func parseAsyncIterable(
    extendedAttributes: [IDLExtendedAttribute]
  ) throws(IDLSyntaxError) -> IDLAsyncIterable {
    let location = try expect("async_iterable").location
    let (keyType, valueType) = try parseOneOrTwoTypeArguments()
    var arguments: [IDLArgument]?
    if consume("(") {
      arguments = try parseArgumentList()
      try expect(")")
    }
    try expect(";")
    return IDLAsyncIterable(
      keyType: keyType,
      valueType: valueType,
      arguments: arguments,
      extendedAttributes: extendedAttributes,
      location: location
    )
  }

  /// `"<" TypeWithExtendedAttributes OptionalType ">"`, as a key type and value type: with one
  /// type argument, there is no key type.
  /// https://webidl.spec.whatwg.org/#prod-OptionalType
  private mutating func parseOneOrTwoTypeArguments() throws(IDLSyntaxError) -> (IDLType?, IDLType) {
    try expect("<")
    let first = try parseTypeWithExtendedAttributes()
    var second: IDLType?
    if consume(",") {
      second = try parseTypeWithExtendedAttributes()
    }
    try expect(">")
    guard let second else { return (nil, first) }
    return (first, second)
  }

  /// https://webidl.spec.whatwg.org/#prod-MaplikeRest
  mutating func parseMaplikeRest(
    isReadOnly: Bool,
    extendedAttributes: [IDLExtendedAttribute]
  ) throws(IDLSyntaxError) -> IDLMaplike {
    let location = try expect("maplike").location
    try expect("<")
    let keyType = try parseTypeWithExtendedAttributes()
    try expect(",")
    let valueType = try parseTypeWithExtendedAttributes()
    try expect(">")
    try expect(";")
    return IDLMaplike(
      keyType: keyType,
      valueType: valueType,
      isReadOnly: isReadOnly,
      extendedAttributes: extendedAttributes,
      location: location
    )
  }

  /// https://webidl.spec.whatwg.org/#prod-SetlikeRest
  mutating func parseSetlikeRest(
    isReadOnly: Bool,
    extendedAttributes: [IDLExtendedAttribute]
  ) throws(IDLSyntaxError) -> IDLSetlike {
    let location = try expect("setlike").location
    try expect("<")
    let valueType = try parseTypeWithExtendedAttributes()
    try expect(">")
    try expect(";")
    return IDLSetlike(
      valueType: valueType,
      isReadOnly: isReadOnly,
      extendedAttributes: extendedAttributes,
      location: location
    )
  }
}
